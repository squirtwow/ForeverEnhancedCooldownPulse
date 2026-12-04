-- Run the addon's real files against a mock game (Tools/Harness.lua) for the
-- pulse itself: its page in the /fecp window, its choices and live preview,
-- its two styles (Quick and Long, each with its own size, time and sound,
-- picked on each row), which cooldowns it lists (every spell you know with
-- a cooldown of its own, from the game data, and your trinkets, potions and
-- bag items, to tick), how it hands the game's duration objects to Cooldown
-- frames of its own without ever reading them, the pulse itself (its fade,
-- growth, queue and sound), moving it, that everything on its page fits, its
-- profiles, its settings over a reload, and how little each change does (a
-- bag change only looks at the items again; the list is read once, by
-- whatever wants it first). The same checks as Forever Enhanced Cooldown
-- Manager's own Cooldown pulse page has, for this addon.
-- Run with: fengari Tools/TestPulse.lua
local H = assert(loadfile("Tools/Harness.lua"))()
local S, Equal, Last, Fire, Note = H.S, H.Equal, H.Last, H.Fire, H.Note

-- Time passing on the pulse while it shows.
local function Run(P, seconds)
    local frame = P.frame
    if S[frame].shown then S[frame].scripts.OnUpdate(frame, seconds) end
end
-- Every pulse showing and waiting played out.
local function Finish(P)
    local frame = P.frame
    while frame and S[frame].shown do S[frame].scripts.OnUpdate(frame, 5) end
end
-- The page's list as text: headers, then each row ticked or not, its name,
-- its cooldown and its style.
local function Rows(page)
    local out = {}
    for _, row in ipairs(page.rows) do
        if S[row].shown then
            if S[row.header].shown then
                out[#out + 1] = S[row.header].text
            else
                out[#out + 1] = (row.check.checked and "[x] " or "[ ] ") .. S[row.name].text .. " " .. S[row.long].text .. " "
                    .. (row.style.selected == "long" and "Long" or "Quick")
            end
        end
    end
    return table.concat(out, " | ")
end
-- A cooldown's row on the page, by its key.
local function RowFor(page, key)
    for _, row in ipairs(page.rows) do
        if row.key == key and S[row].shown then return row end
    end
end
-- Clicks a row's Quick or Long.
local function Switch(row, style)
    row.style.buttons[style == "long" and 2 or 1]:Click()
end
-- The sliders showing, each with its value.
local function Sliders(page)
    local out = {}
    for _, slider in ipairs(page.sliders) do
        if S[slider].shown then out[#out + 1] = S[slider.label].text .. " " .. S[slider.value].text end
    end
    return table.concat(out, ", ")
end
-- One of the pulse's lists in this character's profile, as saved.
local function Profile(list)
    local db = ForeverEnhancedCooldownPulseDB
    local profile = type(db.profiles) == "table" and type(db.chars) == "table" and db.profiles[db.chars[UnitGUID("player")]]
    return profile and profile[list]
end
-- Its keys, in order.
local function Saved(list)
    local keys = {}
    for key in pairs(Profile(list) or {}) do keys[#keys + 1] = tostring(key) end
    table.sort(keys)
    return table.concat(keys, ",")
end
-- What's showing now, and in which style.
local function Now(P)
    local key, _, style = P:Showing()
    return tostring(key) .. " " .. tostring(style)
end
local function Watched(P)
    return (P:Watchers())
end
local SPELLS = "SPELLS | [ ] Barkskin 1 min Quick | [ ] Bash 1 min Quick | [ ] Overpower 5s Quick | [ ] Walk on Air 1.5 min Quick"

-- On from the start, with Forever Enhanced Cooldown Manager's defaults --------------------------

local ns = H.Start(nil)
local P = ns.Pulse
ns.ShowWindow()
local w = FECPFrame
local page = w.pages.pulse
do
    Equal(tostring(S[page].shown) .. " " .. w.selected .. " " .. tostring(S[w.nav.pulse.fill].shown), "true pulse true",
        "the window opens on the Cooldown pulse page, highlighted in the list")
    Equal(tostring(ns.Get("pulse")) .. " " .. tostring(page.master.checked) .. " " .. tostring(page.master.usable),
        "true true true", "on from the start (the user's pick for this addon), its tick free")
    Equal(S[page.master.text].text, "Pulse an icon when a cooldown is ready", "no Needs testing: the user tested it in game")
    local widths = {}
    for _, slider in ipairs(page.sliders) do widths[#widths + 1] = S[slider.value].width end
    Equal(table.concat(widths, " "), "28 28 36 36 36 36", "room for 160% and 2.5s beside each track")
    Equal(page.edit.selected .. " | " .. Sliders(page), "quick | Size 272, Shows for 1.0s, See-through 80%, Grows to 135%",
        "Edit starts on Quick, at the same defaults: Quick's size and time, then the look both styles share")
    Equal(tostring(S[page.slider.pulseLongSize].shown) .. " " .. tostring(S[page.slider.pulseLongTime].shown), "false false",
        "Long's own hidden meanwhile")
    Equal(ns.Get("pulseLongSize") .. " " .. ns.Get("pulseLongTime") .. " " .. ns.Get("pulseLongSound") .. " | "
        .. table.concat(ns.PULSE_LONG_TIME, " ") .. " | " .. table.concat(ns.PULSE_TIME, " ") .. " | "
        .. table.concat(ns.PULSE_SIZE, " ") .. " | " .. table.concat(ns.PULSE_SEE_THROUGH, " ") .. " | " .. table.concat(ns.PULSE_GROW, " "),
        "400 25 none | 3 50 25 | 3 20 10 | 64 512 272 | 0 90 80 | 100 160 135",
        "Long: bigger, 2.5 s and silent to start, up to 5 s (Quick up to 2 s); the same ranges")
    Equal(page.border.selected .. " " .. page.sound.selected .. " " .. S[page.sound.name].text .. " " .. tostring(page.shadow.checked) .. " "
        .. tostring(page.items.checked) .. " " .. tostring(page.volume.checked), "thin none None true true false",
        "a thin border and a shadow, no sound, trinkets and potions too, at the Sound Effects volume")
    Equal(S[page.previewButton.label].text, "Preview Quick", "Preview says which style it plays")
    Equal(ns.Get("pulseX") .. " " .. ns.Get("pulseY") .. " | " .. S[page.where].text, "0 0 | In the middle of your screen.",
        "in the middle of the screen")
    Equal(S[page.status].text, "Nothing to pulse yet: tick some below.", "on with nothing ticked: the title row says what to do")
    Equal(Watched(P) .. " " .. tostring(P.holder) .. " " .. #H.asked, "0 nil 0", "nothing ticked: nothing watched, nothing asked of the game")
    Equal(Rows(page), SPELLS, "every spell you know with a cooldown of its own, by name, each unticked and Quick, with its cooldown;"
        .. " Moonfire and Attack (none), a passive and a spell not learned left out; no potions you don't carry")
    Equal(S[page.about].text, "tick the ones you want to pulse, then pick Quick or Long for each", "the list says what to do")
    local controls = { page.master, page.previewButton, page.move, page.reset, page.shadow, page.items, page.procs, page.volume,
        page.procSound }
    for _, pills in ipairs({ page.edit, page.sound, page.border }) do
        for _, button in ipairs(pills.buttons) do controls[#controls + 1] = button end
    end
    for _, slider in ipairs(page.sliders) do controls[#controls + 1] = slider end
    local plain = 0
    for _, control in ipairs(controls) do
        local hint = Note(control)
        if type(hint) == "string" and #hint > 10 and hint:find("\226\128\148") == nil then plain = plain + 1 end
    end
    Equal(plain .. "/" .. #controls, "23/23", "every control says what it does on hover, no dashes")
    -- See-through: 80% leaves a tenth, and past it, fainter still.
    local shown = {}
    for _, see in ipairs({ 0, 40, 80, 85, 90 }) do
        ns.Set("pulseSeeThrough", see)
        shown[#shown + 1] = string.format("%.3f", P:Opacity())
    end
    Equal(table.concat(shown, " "), "1.000 0.550 0.100 0.070 0.040", "see-through: 80% leaves a tenth, then fainter to 90%")
    -- The checks below were measured at Forever Enhanced Cooldown Manager's first build's look.
    for key, value in pairs({ pulseSize = 320, pulseTime = 7, pulseSeeThrough = 30, pulseGrow = 120 }) do ns.Set(key, value) end
    -- Off and on again from its tick.
    page.master:Click()
    Equal(tostring(ns.Get("pulse")) .. " " .. S[page.status].text, "false Off. Tick the box below to start.", "unticked: off, and how to start")
    page.master:Click()
    Equal(tostring(ns.Get("pulse")), "true", "ticked: on again")
end

-- Ticked: a Cooldown frame of its own for each, handed the game's duration ---------------------

do
    Equal(Note(RowFor(page, "Barkskin").check), "Tick to pulse when Barkskin is ready.", "a row says what ticking does")
    for _, key in ipairs({ "Barkskin", "Bash", "Walk on Air" }) do RowFor(page, key).check:Click() end
    Equal(Saved("pulsePick") .. " | " .. S[page.status].text, "Barkskin,Bash,Walk on Air | 3 cooldowns pulse when they're ready.",
        "three ticked: saved by name in this character's profile, and counted")
    Equal(Rows(page), "SPELLS | [x] Barkskin 1 min Quick | [x] Bash 1 min Quick | [ ] Overpower 5s Quick | [x] Walk on Air 1.5 min Quick",
        "ticked on the page")
    Equal(Note(RowFor(page, "Overpower").style.buttons[1]), "Once ticked, Overpower pulses Quick. Each style has its own size, time"
        .. " and sound, set under Edit above.", "an unticked row's switch says it pulses once ticked")
    Equal(Note(RowFor(page, "Overpower").style.buttons[2]), "Once ticked, Overpower pulses Quick. Click for Long. Each style has its"
        .. " own size, time and sound, set under Edit above.", "and Long says what clicking it does")
end
local count, watchers = P:Watchers()
do
    Equal(count, 3, "ticked: three cooldowns watched")
    local holder = P.holder
    Equal(tostring(S[holder].parent) .. " " .. S[holder].width .. "x" .. S[holder].height .. " "
        .. tostring(Last(holder, "EnableMouse")) .. " " .. tostring(holder:IsVisible()), "nil 1x1 false true",
        "the watchers sit on a shown frame of their own (not hidden with the interface), one unit square, with no mouse")
    local keys = {}
    for key, watch in pairs(watchers) do
        keys[#keys + 1] = key
        local cd = watch.cooldown
        Equal(S[cd].kind .. " " .. S[cd].template .. " " .. tostring(S[cd].parent == holder) .. " " .. tostring(Last(cd, "SetDrawSwipe"))
            .. tostring(Last(cd, "SetDrawEdge")) .. tostring(Last(cd, "SetDrawBling")) .. " "
            .. tostring(Last(cd, "SetHideCountdownNumbers")) .. " " .. tostring(Last(cd, "EnableMouse")),
            "Cooldown CooldownFrameTemplate true falsefalsefalse true false",
            key .. ": Blizzard's Cooldown frame that draws nothing and takes no mouse")
        Equal(rawequal(Last(cd, "SetCooldownFromDurationObject"), H.SEALED), true, key .. ": handed the game's duration as it is")
    end
    table.sort(keys)
    local seen, ids = {}, {}
    for _, id in ipairs(H.asked) do
        if not seen[id] then seen[id], ids[#ids + 1] = true, id end
    end
    table.sort(ids)
    Equal(table.concat(keys, ",") .. " | " .. table.concat(ids, ","), "Barkskin,Bash,Walk on Air | 5211,22812,1259416",
        "each ticked one asked for, without the global cooldown; Overpower, unticked, never")
    -- Cooldowns change: each is asked again, once, on the next frame.
    H.asked = {}
    Fire("SPELL_UPDATE_COOLDOWN")
    Fire("SPELL_UPDATE_COOLDOWN")
    Equal(#H.asked, 0, "nothing asked until the next frame")
    H.Tick(ns)
    Equal(#H.asked, 3, "then each watched spell once, however many events")
    -- In a fight the same, the duration never read.
    H.lockdown = true
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(#H.asked, 6, "in a fight too")
    -- On hold (like Presence of Mind still up): it hasn't started, so it's
    -- cleared, its duration not even asked for, until it starts. The game
    -- may answer the Clear with its done script: no pulse for that.
    local bark = watchers.Barkskin.cooldown
    local clears = S[bark].clears or 0
    S[bark].last.SetCooldownFromDurationObject = nil
    H.held[22812], H.asked = true, {}
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    table.sort(H.asked)
    Equal(table.concat(H.asked, ",") .. " " .. ((S[bark].clears or 0) - clears) .. " "
        .. tostring(Last(bark, "SetCooldownFromDurationObject")) .. " " .. tostring(P:Showing()) .. " " .. tostring(bark.watch ~= nil),
        "5211,1259416 1 nil nil true", "Barkskin's cooldown on hold, in a fight: cleared, never counted from the cast, and no pulse for the clear")
    H.held[22812] = nil
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(rawequal(Last(bark, "SetCooldownFromDurationObject"), H.SEALED), true, "once it starts: handed on")
    -- Only the global cooldown (Barkskin sitting ready, in a fight): the game
    -- says so plainly, so nothing is asked or handed on and the watcher keeps
    -- what it had. Its end is no pulse.
    clears = S[bark].clears or 0
    S[bark].last.SetCooldownFromDurationObject = nil
    H.onGCD[22812], H.asked = true, {}
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    table.sort(H.asked)
    Equal(table.concat(H.asked, ",") .. " " .. ((S[bark].clears or 0) - clears) .. " "
        .. tostring(Last(bark, "SetCooldownFromDurationObject")) .. " " .. tostring(P:Showing()) .. " " .. tostring(bark.watch ~= nil),
        "5211,1259416 0 nil nil true", "only the global cooldown on Barkskin, in a fight: not asked for, not cleared, nothing handed on, no pulse")
    H.onGCD[22812] = nil
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(rawequal(Last(bark, "SetCooldownFromDurationObject"), H.SEALED), true, "past the global cooldown: handed on again")
    -- Shooting a wand: each shot can hand a ready spell a wait of its own, so
    -- spells are handed nothing until the shooting (and its last shot) is over.
    H.worn[18], H.asked = 5240, {}
    Fire("START_AUTOREPEAT_SPELL")
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(#H.asked .. " " .. tostring(P:Wanding()), "0 true", "a wand shooting, in a fight: no spell asked for")
    -- A cooldown already counting before the shooting still pulses as it ends.
    bark:Hide()
    bark:Show()
    H.clock = H.clock + 60
    H.Done(bark)
    Equal(P:Showing(), "Barkskin", "a real cooldown ending while the wand shoots: it pulses")
    Finish(P)
    Fire("STOP_AUTOREPEAT_SPELL")
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(#H.asked .. " " .. tostring(P:Wanding()), "0 true", "the wand stopped, its last shot may still be out: still none asked for")
    H.clock = H.clock + P.WAND_TAIL + .1
    H.RunTimers()
    H.Tick(ns)
    Equal(#H.asked .. " " .. tostring(P:Wanding()), "3 false", "the shooting over: each spell fed again, by itself")
    -- A bow's auto attack runs all fight among real cooldowns: nothing paused.
    H.worn[18], H.asked = 2504, {}
    Fire("START_AUTOREPEAT_SPELL")
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(#H.asked .. " " .. tostring(P:Wanding()), "3 false", "a bow's auto attack: spells fed as usual")
    Fire("STOP_AUTOREPEAT_SPELL")
    Equal(#H.timers, 0, "and nothing waits when it stops")
    -- A wand started, then a loading screen before it's heard to stop: never stuck.
    H.worn[18] = 5240
    Fire("START_AUTOREPEAT_SPELL")
    Fire("PLAYER_ENTERING_WORLD")
    Equal(tostring(P:Wanding()), "false", "a loading screen lets go of the shooting")
    H.Tick(ns)
    H.worn[18] = nil
    H.lockdown = false
end

-- A cooldown done: its icon pulses ---------------------------------------------------------------

local frame
do
    H.clock = H.clock + 5
    local barkskin = watchers.Barkskin.cooldown
    H.Done(barkskin)
    frame = P.frame
    Equal(Now(P), "Barkskin quick", "Barkskin is ready: it pulses, Quick")
    Equal(tostring(S[frame].shown) .. " " .. tostring(S[frame].parent == UIParent) .. " " .. Last(frame, "SetFrameStrata")
        .. " " .. tostring(Last(frame, "EnableMouse")) .. " " .. tostring(Last(frame.art, "EnableMouse")) .. " " .. S[frame].name,
        "true true HIGH false false FECPPulse", "a plain frame of the addon's own, high up, that never takes the mouse")
    local at = S[frame].points[1]
    Equal(S[frame].width .. " " .. table.concat({ at[1], tostring(at[2] == UIParent), at[3], at[4], at[5] }, " "),
        "320 CENTER true CENTER 0 0", "320 big, in the middle of the screen")
    Equal(S[frame.art.texture].texture .. " " .. tostring(S[frame].alpha == 0), "136097 true", "Barkskin's icon, starting unseen")
    local function Look() return string.format("%.3f %.1f", S[frame].alpha, S[frame.art].width) end
    Run(P, .0525)
    Equal(Look(), "0.331 329.2", "fading in fast: half way in after 0.05 s, already growing")
    Run(P, .1575)
    Equal(Look(), "0.663 352.6", "held at full, 30% see-through")
    Run(P, .28)
    Equal(Look(), "0.361 378.2", "fading out, still growing")
    Run(P, .25)
    Equal(tostring(S[frame].shown) .. " " .. tostring(P:Showing()), "false nil", "gone after 0.7 s")
    -- Told twice: once only.
    H.Done(barkskin)
    Equal(tostring(P:Showing()), "nil", "Barkskin done again within 3 seconds is the same one: no second pulse")
    H.clock = H.clock + 3
    H.Done(barkskin)
    Equal(P:Showing(), "Barkskin", "three seconds on, it can pulse again")
    Finish(P)
    -- Just after a loading screen, a login or a reload: no pulses for two seconds.
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(ns)
    local bash = watchers.Bash.cooldown
    H.clock = H.clock + 1.5
    H.Done(bash)
    Equal(tostring(P:Showing()), "nil", "just after a loading screen: no pulse")
    H.clock = H.clock + 1
    H.Done(bash)
    Equal(P:Showing(), "Bash", "two seconds on, it pulses")
    Finish(P)
    -- Shown and done within a global cooldown (Bash sitting ready, handed one
    -- in a fight anyway): no pulse. Shown for its own minute: it pulses.
    H.clock = H.clock + 5
    bash:Hide()
    bash:Show()
    Equal(type(bash.started), "number", "the game shows a watcher as a cooldown starts: the time is noted")
    H.clock = H.clock + 1.5
    H.Done(bash)
    Equal(tostring(P:Showing()), "nil", "a ready spell's watcher done a global cooldown after it showed: no pulse")
    bash:Hide()
    bash:Show()
    H.clock = H.clock + 60
    H.Done(bash)
    Equal(P:Showing(), "Bash", "done a minute after it showed: it pulses")
    Finish(P)
    -- Your cast kicked (Fate): the school's lockout reads as a cooldown on
    -- every spell of it. One that starts just after the interrupt passes
    -- without a pulse; the next real cooldown pulses again.
    Equal(tostring(S[P.driver].events.UNIT_SPELLCAST_INTERRUPTED), "player", "an interrupted cast of yours is heard")
    H.clock = H.clock + 5
    Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
    bash:Hide()
    bash:Show()
    H.clock = H.clock + 4
    H.Done(bash)
    Equal(tostring(P:Showing()), "nil", "a lockout from a kick ending: no pulse")
    H.clock = H.clock + 5
    bash:Hide()
    bash:Show()
    H.clock = H.clock + 60
    H.Done(bash)
    Equal(P:Showing(), "Bash", "a real cooldown after the lockout: it pulses")
    Finish(P)
    -- Early resets too: a cooldown counting that a talent brings back early
    -- (the game hands a zero duration and the watcher stops) pulses then.
    -- On by default (since 29 Nov 2026); never for one only just started,
    -- nor one sitting ready. Turned off first, to check off too.
    Equal(tostring(ns.Get("pulseResets")), "true", "early resets: on by default")
    ns.Set("pulseResets", false)
    local function Reset(after)
        H.zero[5211] = nil
        bash:Hide()
        bash:Show()
        H.clock = H.clock + after
        H.zero[5211] = true
        Fire("SPELL_UPDATE_COOLDOWN")
        H.Tick(ns)
        return tostring(P:Showing()) .. " " .. tostring(bash:IsShown())
    end
    H.clock = H.clock + 5
    Equal(Reset(8), "nil false", "a cooldown reset early, with Early resets off: stopped, no pulse")
    ns.Set("pulseResets", true)
    H.clock = H.clock + 5
    Equal(Reset(8), "Bash false", "with it on, in a fight: it pulses as it comes back")
    Finish(P)
    H.clock = H.clock + 5
    Equal(Reset(1), "nil false", "one only a global cooldown old when it stops: no pulse")
    H.clock = H.clock + 5
    Fire("SPELL_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(tostring(P:Showing()), "nil", "one sitting ready, asked again: no pulse")
    ns.Set("pulseResets", false)
    H.zero = {}
    -- With the interface hidden (Alt+Z), none.
    H.clock = H.clock + 5
    S[UIParent].shown = false
    H.Done(watchers["Walk on Air"].cooldown)
    S[UIParent].shown = true
    Equal(tostring(P:Showing()), "nil", "the interface hidden: no pulse")
    Equal(#H.sounds, 0, "no sound chosen, none played")
    -- Hidden mid-pulse with the interface: what showed and waited is let go.
    for _, key in ipairs({ "h1", "h2", "h3" }) do P:Queue(1, key) end
    S[frame].scripts.OnHide(frame)
    local key, waiting = P:Showing()
    Equal(tostring(key) .. " " .. waiting .. " " .. tostring(S[frame].shown), "nil 0 false",
        "the interface hidden mid-pulse: nothing left showing or waiting")
    Equal(tostring(P:Queue(1, "after")) .. " " .. P:Showing(), "true after", "and the next pulse shows as usual")
    Finish(P)
end

-- Several at once: one after another, never a flood --------------------------------------------

do
    local took = {}
    for _, key in ipairs({ "a", "b", "c", "d", "e", "b" }) do took[#took + 1] = tostring(P:Queue(1, key)) end
    Equal(table.concat(took, " "), "true true true true false false",
        "one shows and three wait; any more are let go, and one already waiting isn't added again")
    local order = {}
    for _ = 1, 5 do
        order[#order + 1] = tostring(P:Showing())
        Run(P, 1)
    end
    Equal(table.concat(order, " "), "a b c d nil", "one after another, each in full, never stacked")
    Equal(tostring(P:Queue(1, "a")), "true", "and once played out, room again")
    Finish(P)
end

-- Sound, Master volume, border and shadow ---------------------------------------------------------

do
    page.sound.buttons[3]:Click()
    Equal(ns.Get("pulseSound") .. " " .. S[page.sound.name].text .. " " .. table.concat(H.sounds, ","), "chime Chime 316447 SFX",
        "the next arrow: Chime, and it plays")
    P:Queue(1, "x")
    Equal(#H.sounds .. " " .. H.sounds[#H.sounds], "2 316447 SFX", "and each pulse plays it")
    Finish(P)
    page.sound.buttons[3]:Click()
    Equal(H.sounds[#H.sounds], "316493 SFX", "Bell")
    local heard = #H.sounds
    page.sound.buttons[2]:Click()
    Equal((#H.sounds - heard) .. " " .. H.sounds[#H.sounds] .. " " .. ns.Get("pulseSound"), "1 316493 SFX bell", "its name plays it again, still Bell")
    -- Play at Master volume: the same sound, on the game's Master channel.
    page.volume:Click()
    page.sound.buttons[2]:Click()
    Equal(tostring(ns.Get("pulseMaster")) .. " " .. H.sounds[#H.sounds], "true 316493 Master", "Play at Master volume: played on Master")
    P:Queue(1, "master")
    Equal(H.sounds[#H.sounds], "316493 Master", "a pulse too")
    Finish(P)
    page.volume:Click()
    page.sound.buttons[2]:Click()
    Equal(tostring(ns.Get("pulseMaster")) .. " " .. H.sounds[#H.sounds], "false 316493 SFX", "unticked: Sound Effects again")
    -- Round the list both ways.
    page.sound.buttons[1]:Click()
    page.sound.buttons[1]:Click()
    Equal(ns.Get("pulseSound"), "none", "the back arrow: Chime, then None")
    heard = #H.sounds
    page.sound.buttons[2]:Click()
    Equal(#H.sounds - heard, 0, "None plays nothing")
    page.sound.buttons[1]:Click()
    Equal(ns.Get("pulseSound") .. " " .. S[page.sound.name].text, "anvil Anvil", "back from None: round to the last")
    page.sound.buttons[3]:Click()
    Equal(ns.Get("pulseSound"), "none", "and on from the last: None")
    local missing, kits = {}, {}
    for _, key in ipairs(ns.PULSE_SOUND_KEYS) do
        local kit = P.SOUNDS[key]
        if key ~= "none" and not (kit and ns.PULSE_SOUND_NAMES[key] and not kits[kit]) then missing[#missing + 1] = key end
        if kit then kits[kit] = true end
    end
    Equal(#ns.PULSE_SOUND_KEYS .. " [" .. table.concat(missing, ",") .. "]", "16 []", "None and 15 sounds, each its own, with a name")
    heard = #H.sounds
    P:Queue(1, "y")
    Finish(P)
    Equal(#H.sounds .. " " .. ns.Get("pulseLongSound"), heard .. " none", "None: silent; and all of it Quick's, Long's sound untouched")

    local art = frame.art
    local function Ring(ring) return tostring(S[ring[1]].shown) .. " " .. S[ring[1]].height end
    P:Queue(1, "look")
    Equal(Ring(art.border) .. " " .. Last(art.border[1], "SetColorTexture", 4) .. " | " .. Ring(art.shadow[1]) .. " "
        .. Ring(art.shadow[4]) .. " " .. S[art.shadow[4][1]].points[1][5] .. " " .. Last(art.shadow[1][1], "SetColorTexture", 4),
        "true 2 1 | true 5 true 5 17 0.55", "at 320: a thin dark border 2 thick, then a soft shadow of four rings 5 thick, fading out")
    Finish(P)
    page.border.buttons[3]:Click()
    page.shadow:Click()
    P:Queue(1, "look 2")
    Equal(Ring(art.border) .. " | " .. tostring(S[art.shadow[1][1]].shown), "true 5 | false", "Thick, and Shadow unticked")
    Finish(P)
    page.border.buttons[1]:Click()
    P:Queue(1, "look 3")
    Equal(tostring(S[art.border[1]].shown), "false", "None: no border")
    Finish(P)
    page.border.buttons[2]:Click()
    page.shadow:Click()
    Equal(ns.Get("pulseBorder") .. " " .. tostring(ns.Get("pulseShadow")), "thin true", "back to thin with a shadow")
end

-- Two styles: Quick or Long, picked on each row ------------------------------------------------

do
    local bark = RowFor(page, "Barkskin")
    Equal(S[bark.style.buttons[1].label].text .. " " .. S[bark.style.buttons[2].label].text .. " " .. bark.style.selected .. " "
        .. S[bark.style].width .. " " .. table.concat(S[bark.style].points[1], " "), "Quick Long quick 96 RIGHT -4 0",
        "each row has a small Quick | Long switch on its right, on Quick to start")
    Switch(bark, "long")
    Equal(Note(bark.style.buttons[1]):sub(1, 39), "Barkskin pulses Long. Click for Quick. ", "switched: says Long, and Quick goes back")
    Equal(Saved("pulseStyle") .. " " .. Profile("pulseStyle").Barkskin .. " | " .. Rows(page),
        "Barkskin long | SPELLS | [x] Barkskin 1 min Long | [x] Bash 1 min Quick | [ ] Overpower 5s Quick | [x] Walk on Air 1.5 min Quick",
        "switched to Long: saved, the rest stay Quick")
    -- Its pulse: Long's own size, time and sound.
    H.clock = H.clock + 5
    local heard = #H.sounds
    H.Done(watchers.Barkskin.cooldown)
    Equal(Now(P) .. " " .. S[frame].width .. " " .. (#H.sounds - heard), "Barkskin long 400 0",
        "Barkskin pulses Long: 400 big, with Long's sound (none yet)")
    Run(P, .1875)
    Equal(string.format("%.3f %.0f", S[frame].alpha, S[frame.art].width), "0.331 412",
        "fading in over Long's time: half way in after 0.19 s, growing as Quick's do")
    Run(P, 2.2)
    Equal(tostring(S[frame].shown), "true", "still there at 2.4 s")
    Run(P, .2)
    Equal(Now(P), "nil nil", "gone after 2.5 s")
    H.Done(watchers.Bash.cooldown)
    Equal(Now(P) .. " " .. S[frame].width, "Bash quick 320", "Bash still pulses Quick, 320 big")
    Finish(P)

    -- Edit: Long. The page shows and sets Long's own.
    page.edit.buttons[2]:Click()
    Equal(P.editing .. " " .. page.edit.selected .. " | " .. Sliders(page) .. " | " .. page.sound.selected .. " | "
        .. S[page.previewButton.label].text, "long long | Size 400, Shows for 2.5s, See-through 30%, Grows to 120% | none | Preview Long",
        "Edit: Long. Long's own size, time and sound, then the shared look")
    page.slider.pulseLongSize:Choose(448)
    page.slider.pulseLongTime:Choose(40)
    page.sound.buttons[3]:Click()
    page.sound.buttons[3]:Click()
    Equal(ns.Get("pulseLongSize") .. " " .. ns.Get("pulseLongTime") .. " " .. ns.Get("pulseLongSound") .. " " .. H.sounds[#H.sounds] .. " | "
        .. ns.Get("pulseSize") .. " " .. ns.Get("pulseTime") .. " " .. ns.Get("pulseSound"), "448 40 bell 316493 SFX | 320 7 none",
        "Long's size, time and sound set (Bell played as picked); Quick's unchanged")
    Equal(Note(page.sound.buttons[1]), "A sound with each Long pulse. The arrows step through them and play each one; click its name to"
        .. " hear it again.", "the sound says which style it's for")
    heard = #H.sounds
    page.previewButton:Click()
    Equal(Now(P) .. " " .. S[frame].width .. " " .. (#H.sounds - heard) .. " " .. H.sounds[#H.sounds] .. " " .. Last(frame, "SetFrameStrata"),
        "preview long 448 1 316493 SFX TOOLTIP", "Preview: a Long pulse, its size and bell, over the window")
    Run(P, 3.9)
    Equal(tostring(S[frame].shown), "true", "for Long's 4 s")
    Finish(P)
    -- Edit: Quick again, and Preview plays Quick.
    page.edit.buttons[1]:Click()
    page.previewButton:Click()
    Equal(P.editing .. " " .. Now(P) .. " " .. S[frame].width, "quick preview quick 320", "Edit: Quick. Preview plays Quick")
    -- Edit switched while a preview shows: the new Preview takes its place at once.
    page.edit.buttons[2]:Click()
    page.previewButton:Click()
    Equal(Now(P) .. " " .. S[frame].width .. " " .. select(2, P:Showing()), "preview long 448 0",
        "Preview Quick showing, Edit: Long, Preview: Long at once, nothing left waiting")
    page.edit.buttons[1]:Click()
    page.previewButton:Click()
    Equal(tostring(P:Preview()) .. " " .. Now(P), "false preview quick", "the same style again: the one showing carries on")
    Finish(P)
    Switch(RowFor(page, "Barkskin"), "quick")
    Equal(tostring(Profile("pulseStyle").Barkskin) .. " " .. RowFor(page, "Barkskin").style.selected, "nil quick",
        "back to Quick: nothing saved")
end

-- Trinkets and potions -------------------------------------------------------------------------------

do
    H.worn[13] = 9999
    H.counts[118] = 2
    Fire("PLAYER_EQUIPMENT_CHANGED")
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    Equal(tostring(watchers["slot:13"]) .. " " .. tostring(watchers["family:healing"]) .. " | " .. Rows(page),
        "nil nil | " .. SPELLS:gsub("%[ %] Barkskin", "[x] Barkskin"):gsub("%[ %] Bash", "[x] Bash"):gsub("%[ %] Walk", "[x] Walk")
        .. " | ITEMS | [ ] Trinket 1: Lucky Charm trinket Quick | [ ] Healing Potions in your bags Quick",
        "a trinket with a use put on, and a healing potion carried: listed under Items at once, unticked, so not watched")
    RowFor(page, "slot:13").check:Click()
    RowFor(page, "family:healing").check:Click()
    Equal(tostring(watchers["slot:13"] ~= nil) .. " " .. tostring(watchers["family:healing"] ~= nil) .. " " .. Saved("pulsePick"),
        "true true Barkskin,Bash,Walk on Air,family:healing,slot:13", "ticked: watched, saved with the spells")
    Equal(S[page.status].text, "5 cooldowns pulse when they're ready.", "counted")
    -- Plain numbers: a cooldown running is handed on; one only as long as
    -- the global cooldown is cleared, never counted, and its clear no pulse.
    H.trinketCooldowns[13], H.itemCooldown = { 50, 120, 1 }, { 100, 1.5, 1 }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(ns)
    local trinketCd, potionCd = watchers["slot:13"].cooldown, watchers["family:healing"].cooldown
    Equal(tostring(Last(trinketCd, "SetCooldown", 1)) .. " " .. tostring(Last(trinketCd, "SetCooldown", 2)), "50 120",
        "the trinket's cooldown handed on")
    Equal(tostring(Last(potionCd, "SetCooldown")) .. " " .. tostring((S[potionCd].clears or 0) > 0) .. " " .. tostring(P:Showing()),
        "nil true nil", "the global cooldown alone: cleared, and no pulse for it")
    -- Hidden in a fight: the watcher keeps what it had.
    H.lockdown = true
    H.trinketCooldowns[13] = { H.SECRET, H.SECRET, 1 }
    S[trinketCd].last.SetCooldown = nil
    local clears = S[trinketCd].clears or 0
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(tostring(Last(trinketCd, "SetCooldown")) .. " " .. ((S[trinketCd].clears or 0) - clears), "nil 0",
        "secret numbers: left as they were")
    H.lockdown = false
    H.trinketCooldowns[13] = { 0, 0, 1 }
    H.clock = H.clock + 5
    H.Done(potionCd)
    Equal(P:Showing() .. " " .. S[frame.art.texture].texture, "family:healing 888", "a potion ready pulses its own icon")
    Finish(P)
    -- An item can be Long too.
    Switch(RowFor(page, "family:healing"), "long")
    H.clock = H.clock + 5
    H.Done(potionCd)
    Equal(Now(P) .. " " .. Profile("pulseStyle")["family:healing"], "family:healing long long", "Healing Potions switched to Long: pulse Long")
    Finish(P)
    -- On hold (not enabled: 0, or false as C_Item says it): not counted.
    for _, enable in ipairs({ 0, false }) do
        H.itemCooldown = { 100, 120, enable }
        S[potionCd].last.SetCooldown = nil
        Fire("BAG_UPDATE_COOLDOWN")
        H.Tick(ns)
        Equal(tostring(Last(potionCd, "SetCooldown")), "nil", "a cooldown on hold (" .. tostring(enable) .. "): not counted")
    end
    H.itemCooldown = { 100, 120, true }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(ns)
    Equal(tostring(Last(potionCd, "SetCooldown", 2)), "120", "enabled (true from C_Item): counted")
    -- Your last one drunk: none left to drink, so no pulse, and the row says so.
    H.counts[118] = 0
    H.clock = H.clock + 5
    H.Done(potionCd)
    Equal(tostring(P:Showing()), "nil", "a potion you carry none of now: no pulse")
    w:Refresh()
    Equal(Rows(page):match("ITEMS.*"), "ITEMS | [x] Trinket 1: Lucky Charm trinket Quick | [x] Healing Potions none left Long",
        "ticked, it stays listed, saying none are left")
    -- Healing and Mana Potions share one cooldown: one pulse, not two.
    H.counts[118], H.counts[2455] = 1, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    RowFor(page, "family:mana").check:Click()
    H.itemCooldown = { 200, 120, true }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(ns)
    H.clock = H.clock + 5
    H.Done(potionCd)
    H.Done(watchers["family:mana"].cooldown)
    local key, waiting, style = P:Showing()
    Equal(key .. " " .. waiting .. " " .. style, "cd:200:120 0 long", "potions sharing a cooldown: one pulse, the second let go")
    Finish(P)
    Switch(RowFor(page, "family:healing"), "quick")
    RowFor(page, "family:mana").check:Click()
    Equal(tostring(watchers["family:mana"]) .. " " .. Saved("pulseStyle"), "nil ", "Mana Potions unticked: not watched; nothing Long")
    -- A bag item with a use, straight from your bags.
    H.bag[1] = { itemID = 6948, hyperlink = "|cffffffff|Hitem:6948::|h[Hearthstone]|h|r", iconFileID = 134414 }
    H.counts[6948] = 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    Equal(Rows(page):match("ITEMS.*"), "ITEMS | [x] Trinket 1: Lucky Charm trinket Quick | [x] Healing Potions in your bags Quick"
        .. " | [ ] Mana Potions in your bags Quick | [ ] Hearthstone in your bags Quick",
        "potions you carry and bag items with a use, listed from your bags, unticked")
    -- Bag items, trinkets, healthstones and potions: each tick says what it
    -- does, none marked experimental.
    do
        local trinketRow, potionRow = RowFor(page, "slot:13"), RowFor(page, "family:healing")
        trinketRow.check:SetChecked(false)
        potionRow.check:SetChecked(false)
        Equal(Note(RowFor(page, "item:6948").check) .. " | " .. Note(RowFor(page, "family:mana").check) .. " | "
            .. Note(trinketRow.check) .. " | " .. Note(potionRow.check),
            "Tick to pulse when Hearthstone is ready. | Tick to pulse when Mana Potions is ready."
            .. " | Tick to pulse when Trinket 1: Lucky Charm is ready. | Tick to pulse when Healing Potions is ready.",
            "bag items, trinkets and potions: none marked experimental on their ticks")
        trinketRow.check:SetChecked(true)
        potionRow.check:SetChecked(true)
    end
    RowFor(page, "item:6948").check:Click()
    Equal(tostring(watchers["item:6948"] ~= nil) .. " " .. tostring(Profile("pulsePick")["item:6948"]) .. " "
        .. Note(RowFor(page, "item:6948").check), "true true Untick to leave Hearthstone out.", "ticked: watched, its note says how to leave it out")
    -- Run out of it, /fecp open (its list shows your bags): read again, gone.
    -- Carrying it again, with /fecp shut: read again, watched again.
    H.bag[1], H.counts[6948] = nil, 0
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    Equal(tostring(watchers["item:6948"]), "nil", "none left: not watched")
    w:Hide()
    -- A count the game keeps secret is never compared: not read again yet.
    local reads = ns.Spells:Reads()
    H.counts[6948] = H.SECRET
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    Equal(tostring(watchers["item:6948"]) .. " " .. (ns.Spells:Reads() - reads), "nil 0",
        "a count the game keeps secret: never compared, not read again")
    H.bag[1], H.counts[6948] = { itemID = 6948, hyperlink = "|cffffffff|Hitem:6948::|h[Hearthstone]|h|r", iconFileID = 134414 }, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    Equal(tostring(watchers["item:6948"] ~= nil) .. " " .. (ns.Spells:Reads() - reads), "true 1",
        "back in your bags: read again once, watched again, the window shut")
    w:Show()
    RowFor(page, "item:6948").check:Click()
    H.bag[1], H.counts[6948] = nil, 0
    -- Food and recipes have a use but no cooldown to show: not listed. But
    -- Thistle Tea (Food & Drink, with a cooldown of its own) is, as in
    -- Forever Enhanced Cooldown Manager's pulse.
    H.bag[1] = { itemID = 117, hyperlink = "|cffffffff|Hitem:117::|h[Tough Jerky]|h|r", iconFileID = 1 }
    H.bag[2] = { itemID = 2698, hyperlink = "|cffffffff|Hitem:2698::|h[Recipe]|h|r", iconFileID = 1 }
    H.bag[3] = { itemID = 7676, hyperlink = "|cffffffff|Hitem:7676::|h[Thistle Tea]|h|r", iconFileID = 1 }
    H.counts[117], H.counts[2698], H.counts[7676] = 1, 1, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    local tea = RowFor(page, "item:7676")
    Equal(tostring((RowFor(page, "item:117"))) .. " " .. tostring((RowFor(page, "item:2698"))) .. " | "
        .. tostring(tea and S[tea.name].text), "nil nil | Thistle Tea",
        "food and recipes: not listed; Thistle Tea, with a cooldown of its own, is")
    H.bag[1], H.bag[2], H.bag[3] = nil, nil, nil
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(ns)
    page.items:Click()
    Equal(tostring(watchers["slot:13"]) .. " " .. tostring(watchers["family:healing"]) .. " | " .. Rows(page),
        "nil nil | SPELLS | [x] Barkskin 1 min Quick | [x] Bash 1 min Quick | [ ] Overpower 5s Quick | [x] Walk on Air 1.5 min Quick",
        "Trinkets and potions too unticked: spells only")
    page.items:Click()
    Equal(Watched(P), 5, "ticked again: all five watched")
end

-- Ticking and unticking ------------------------------------------------------------------------------

do
    local bashRow = RowFor(page, "Bash")
    local reach = Last(bashRow.check, "SetHitRectInsets", 2)
    Equal(reach .. " " .. tostring(4 + 16 - reach < S[bashRow].width - 4 - S[bashRow.style].width), "-448 true",
        "the whole row clicks its tick, up to its switch")
    Equal(Note(bashRow.check), "Untick to leave Bash out.", "and says what unticking does")
    local old = watchers.Bash.cooldown
    bashRow.check:Click()
    Equal(tostring(Profile("pulsePick").Bash) .. " " .. tostring(watchers.Bash) .. " " .. tostring(old.watch) .. " "
        .. tostring(bashRow.check.checked) .. " " .. S[bashRow.style].alpha, "nil nil nil false 1",
        "unticked: forgotten, its watcher let go, its switch still full strength")
    Equal(S[page.status].text, "4 cooldowns pulse when they're ready.", "one fewer")
    H.clock = H.clock + 5
    H.Done(old)
    Equal(tostring(P:Showing()), "nil", "a watcher let go says nothing")
    bashRow.check:Click()
    Equal(tostring(Profile("pulsePick").Bash) .. " " .. tostring(watchers.Bash ~= nil), "true true", "ticked again: back")
end

-- Moving it ---------------------------------------------------------------------------------------------

do
    page.move:Click()
    local mover = P.mover
    Equal(tostring(P:Moving()) .. " " .. tostring(S[w].shown), "true false", "Move: the box shows and the window steps aside")
    Equal(S[mover].width .. " " .. Last(mover, "SetFrameStrata") .. " " .. tostring(Last(mover, "EnableMouse")) .. " "
        .. tostring(Last(mover, "SetClampedToScreen")) .. " " .. tostring(Last(mover, "RegisterForDrag")) .. " " .. S[mover].name,
        "320 DIALOG true true LeftButton FECPPulseMover", "Quick's size, draggable, kept on the screen")
    Equal(S[mover.icon].texture .. " " .. S[mover.title].text .. " " .. S[mover.done.label].text, "136097 COOLDOWN PULSE Done",
        "your first cooldown's icon in it, named, with Done")
    -- Dragged so its middle is 100 right of the screen's and 50 down (the screen's middle is at 500, 400).
    S[mover].cx, S[mover].cy = 600, 350
    S[mover].scripts.OnDragStart(mover)
    S[mover].scripts.OnDragStop(mover)
    local at = S[mover].points[1]
    Equal(ns.Get("pulseX") .. " " .. ns.Get("pulseY") .. " | " .. table.concat({ at[1], tostring(at[2] == UIParent), at[3], at[4], at[5] }, " "),
        "100 -50 | CENTER true CENTER 100 -50", "let go: saved from the middle of the screen")
    Equal(tostring(Last(mover, "SetUserPlaced")) .. " " .. tostring(mover.dragging), "false nil", "kept out of the game's own layout")
    P:Queue(1, "moved")
    Equal(S[frame].points[1][4] .. " " .. S[frame].points[1][5], "100 -50", "the pulse shows there")
    Finish(P)
    P:Queue(1, "moved long", nil, "long")
    Equal(S[frame].width .. " " .. S[frame].points[1][4] .. " " .. S[frame].points[1][5], "448 100 -50", "a Long pulse too")
    Finish(P)
    mover.done:Click()
    Equal(tostring(P:Moving()) .. " " .. tostring(S[w].shown) .. " " .. w.selected, "false true pulse",
        "Done: the box goes, and the window comes back on this page")
    page.edit.buttons[2]:Click()
    page.move:Click()
    Equal(S[mover].width, 448, "with Long picked under Edit: a box Long's size")
    mover.done:Click()
    page.edit.buttons[1]:Click()
    page.move:Click()
    S[mover].scripts.OnMouseUp(mover, "LeftButton")
    Equal(tostring(P:Moving()), "true", "a left click is only a drag")
    S[mover].scripts.OnMouseUp(mover, "RightButton")
    Equal(tostring(P:Moving()) .. " " .. tostring(S[w].shown) .. " " .. tostring(ns.Get("pulseX")), "false true 100",
        "a right-click finishes too, where it was put")
    Equal(S[page.where].text, "Moved 100 right and 50 down from the middle.", "the page says where, in plain words")
    local spot = S[page.spotBox].points[1]
    Equal(string.format("%.1f %.1f %.1f", S[page.spotBox].width, spot[4], spot[5]), "27.5 8.6 -4.3",
        "the small screen shows it there, to scale")
    page.reset:Click()
    Equal(ns.Get("pulseX") .. " " .. ns.Get("pulseY") .. " | " .. S[page.where].text .. " | " .. S[w.note].text,
        "0 0 | In the middle of your screen. | The pulse is back in the middle of your screen.", "Reset: the middle again")
    -- Not in a fight, and a fight ends a move.
    H.lockdown = true
    page.move:Click()
    Equal(tostring(P:Moving()) .. " " .. S[w.note].text, "false Finish the fight first, then move it.", "in a fight: not now, and why")
    H.lockdown = false
    page.move:Click()
    H.Combat(true)
    Equal(tostring(P:Moving()) .. " " .. ns.Get("pulseX"), "false 0", "a fight starting puts the box away")
    H.Combat(false)
    -- Mid-drag: where it is now is kept (50 left of the middle and 100 up).
    page.move:Click()
    S[mover].cx, S[mover].cy = 450, 500
    S[mover].scripts.OnDragStart(mover)
    S[mover].last.SetUserPlaced = nil
    H.Combat(true)
    Equal(tostring(P:Moving()) .. " " .. ns.Get("pulseX") .. " " .. ns.Get("pulseY") .. " " .. tostring(Last(mover, "SetUserPlaced"))
        .. " " .. tostring(mover.dragging), "false -50 100 false nil", "a fight starting mid-drag: the box goes, where it was put kept")
    H.Combat(false)
    ns.ShowWindow()
    w:Select("pulse")
    Equal(S[page.where].text, "Moved 50 left and 100 up from the middle.", "the page says so")
    page.reset:Click()
    ns.Set("pulseY", -40)
    w:Refresh()
    Equal(S[page.where].text, "Moved 40 down from the middle.", "one way only")
    page.reset:Click()
end

-- The live preview, and Preview while it's off ------------------------------------------------------

do
    Equal(S[page.screen].width .. "x" .. S[page.screen].height .. " " .. S[page.spotBox].width, "117x66 27.5",
        "a small screen the shape of yours, the pulse on it to scale")
    S[UIParent].width = 2732
    w:Refresh()
    Equal(S[page.screen].width .. "x" .. S[page.screen].height .. " " .. string.format("%.1f", S[page.spotBox].width), "172x48 20.1",
        "a very wide screen: no wider than its room, the pulse still to scale")
    S[UIParent].width = 1366
    w:Refresh()
    Equal(S[page.sample.texture].texture .. " " .. S[page.spot.texture].texture, "136097 136097", "your first cooldown's icon")
    local tray = page.tray
    S[tray].scripts.OnUpdate(tray, .0525)
    Equal(string.format("%.3f %.1f %.2f", S[page.sample].alpha, S[page.sample].width, S[page.spot].width), "0.331 41.2 28.29",
        "both pulse as the real one does")
    S[tray].scripts.OnUpdate(tray, 1)
    Equal(S[page.sample].alpha, 0, "then rest a moment before the next")
    page.master:Click()
    Equal(Watched(P) .. " " .. tostring(watchers.Barkskin), "0 nil", "off: nothing watched")
    page.previewButton:Click()
    Equal(P:Showing() .. " " .. Last(frame, "SetFrameStrata") .. " " .. S[frame.art.texture].texture, "preview TOOLTIP 136097",
        "Preview: a pulse now, over the window, with your first cooldown's icon, even while it's off")
    Finish(P)
    page.master:Click()
    Equal(Watched(P), 5, "on again: all five watched")
end

-- Everything fits: each label clear of its control, nothing on anything else ------------------------

do
    local Wide = H.Wide
    -- Every piece of the options showing: inside them, and none on another.
    local function Laid()
        local left, top, right, bottom = H.Rect(page.options)
        local rects, outside, overlaps = {}, {}, {}
        for _, obj in ipairs(H.objects) do
            if S[obj].parent == page.options and S[obj].shown then
                local l, t, r, b = H.Rect(obj)
                local name = S[obj].text or (obj.text and S[obj.text].text) or (obj.label and S[obj.label].text) or S[obj].kind
                if l < left or t < top or r > right or b > bottom then outside[#outside + 1] = name end
                for _, other in ipairs(rects) do
                    if l < other[3] and other[1] < r and t < other[4] and other[2] < b then overlaps[#overlaps + 1] = name .. " on " .. other[5] end
                end
                rects[#rects + 1] = { l, t, r, b, name }
            end
        end
        return #rects .. " | " .. table.concat(outside, ", ") .. " | " .. table.concat(overlaps, ", ")
    end
    for i, style in ipairs({ "Quick", "Long" }) do
        page.edit.buttons[i]:Click()
        Equal(Laid(), "17 |  | ", style .. " under Edit: every tick (Sound on procs too), label, choice and slider inside the options,"
            .. " none on another")
    end
    page.edit.buttons[1]:Click()
    Equal(H.Problems2D(page), "", "every piece of the page inside it, none on another")
    -- Each slider's label clear of its track, and each value clear of the thumb.
    local limits = { pulseSize = ns.PULSE_SIZE, pulseLongSize = ns.PULSE_LONG_SIZE, pulseTime = ns.PULSE_TIME,
        pulseLongTime = ns.PULSE_LONG_TIME, pulseSeeThrough = ns.PULSE_SEE_THROUGH, pulseGrow = ns.PULSE_GROW }
    local tight = {}
    for _, slider in ipairs(page.sliders) do
        local track = S[slider.track].points
        local label = S[slider.label]
        if Wide(label.text, label.template) + 5 + 3 > track[1][2] then tight[#tight + 1] = label.text end
        for _, value in ipairs({ limits[slider.key][1], limits[slider.key][2] }) do
            slider:Set(value)
            local shown = S[slider.value]
            if Wide(shown.text, shown.template) + 5 > -track[2][2] or Wide(shown.text, shown.template) > shown.width then
                tight[#tight + 1] = slider.key .. " at " .. shown.text
            end
        end
        slider:Set(ns.Get(slider.key))
    end
    for _, pills in ipairs({ page.edit, page.sound, page.border }) do
        local label = S[pills.label]
        if Wide(label.text, label.template) + 6 > S[pills].points[1][2] - label.points[1][2] then tight[#tight + 1] = label.text end
        for _, button in ipairs(pills.buttons) do
            local name = S[button.label]
            if Wide(name.text, name.template) + 4 > S[button].width then tight[#tight + 1] = name.text end
        end
    end
    local row = RowFor(page, "family:healing")
    for _, text in ipairs({ "in your bags", "none left", "trinket", "1.5 min", "2 hours" }) do
        if Wide(text, S[row.long].template) > S[row.long].width then tight[#tight + 1] = text end
    end
    local room = S[page.sound.play].width
    for _, key in ipairs(ns.PULSE_SOUND_KEYS) do
        if Wide(ns.PULSE_SOUND_NAMES[key], S[page.sound.name].template) + 4 > room then tight[#tight + 1] = ns.PULSE_SOUND_NAMES[key] end
    end
    Equal(table.concat(tight, ", "), "", "every label beside its control with room to spare, every value and name inside its own")
    -- The title row: the longest it says, clear of Preview.
    local title = S[page.title]
    local from = 16 + Wide(title.text, title.template) + 10
    local longest = 0
    for _, said in ipairs({ "Off. Tick the box below to start.", "Nothing to pulse yet: tick some below.",
        "12 cooldowns pulse when they're ready.", "Running in Forever Enhanced Cooldown Manager instead.",
        "12 cooldowns pulse when ready, 12 procs as they land.", "12 procs pulse as they land." }) do
        longest = math.max(longest, Wide(said, S[page.status].template))
    end
    local previewLeft = 638 - 16 - S[page.previewButton].width
    Equal(tostring(from + longest + 8 <= previewLeft), "true", "the title row, saying the most it can, clear of Preview")
    -- Our own plain words, and no long dashes.
    local found = {}
    for _, obj in ipairs(H.objects) do
        local text = S[obj].kind == "FontString" and S[obj].text
        if type(text) == "string" and H.Inside(obj, w) and text:find("\226\128\148") then found[#found + 1] = text end
    end
    Equal(table.concat(found, ", "), "", "no long dashes in the window")
end

-- The game data: each spell's base cooldown --------------------------------------------------------------

do
    Equal(P:BaseCooldown(22812) .. " " .. P:BaseCooldown(871) .. " " .. P:BaseCooldown(1856) .. " " .. P:BaseCooldown(8921) .. " "
        .. P:BaseCooldown(6603) .. " " .. P:BaseCooldown(17), "60 900 300 0 0 4",
        "from the game data: Barkskin, Shield Wall, Vanish, Power Word: Shield; Moonfire and Attack have none")
    Equal(P:BaseCooldown(1312002) .. " " .. P:BaseCooldown(400640) .. " " .. P:BaseCooldown(1240047), "8 8 8",
        "Ice Lance 8 sec at every rank (ranks 2 to 6 from the 30 Oct hotfix), so it's offered past rank 1")
    Equal(P:BaseCooldown(1464) .. " " .. P:BaseCooldown(11605) .. " " .. P:BaseCooldown(17364) .. " " .. P:BaseCooldown(408521) .. " "
        .. P:BaseCooldown(437009) .. " " .. P:BaseCooldown(1322605), "15 15 8 12 30 8",
        "Blizzard's notes for launch: Slam, Stormstrike (8 from build 70959), Riptide, Totemic Call; Shifting Power from build 70753's data")
    Equal(P:BaseCooldown(999999), 0, "a spell the data doesn't cover, with no way to ask: none")
    _G.GetSpellBaseCooldown = function(id)
        if id == 999999 then return 45000, 1500 end
        if id == 999998 then return H.SECRETS.number end
        return 99000
    end
    Equal(string.format("%g %g %g", P:BaseCooldown(999999), P:BaseCooldown(999998), P:BaseCooldown(8921)), "45 0 0",
        "asked of the game only for a spell the data doesn't cover, and only a plain answer counts")
    _G.GetSpellBaseCooldown = nil
    Equal(ns.PulseLong(4) .. ", " .. ns.PulseLong(45) .. ", " .. ns.PulseLong(90) .. ", " .. ns.PulseLong(180) .. ", "
        .. ns.PulseLong(3600), "4s, 45s, 1.5 min, 3 min, 1 hour", "a cooldown in plain words")
end

-- Ticks follow the profile ---------------------------------------------------------------------

do
    local own = ns.ProfileName()
    Equal(own .. " | " .. tostring(ForeverEnhancedCooldownPulseDB.pulsePick) .. " " .. Saved("pulsePick"),
        "Zriel (Druid) - Zephras | nil Barkskin,Bash,Walk on Air,family:healing,slot:13",
        "each character its own profile at first, its ticks saved in it")
    ns.SetPulseStyle("Bash", "long")
    local made, said = ns.NewProfile("Empty")
    w:Refresh()
    Equal(tostring(made) .. " " .. said .. " " .. Watched(P) .. " [" .. Saved("pulsePick") .. "] " .. RowFor(page, "Bash").style.selected,
        "true Made Empty, and switched to it. 0 [] quick", "a new, empty profile: nothing ticked, all Quick, nothing watched")
    ns.UseProfile(own)
    w:Refresh()
    Equal(Watched(P) .. " " .. RowFor(page, "Bash").style.selected, "5 long", "back on your own: your ticks and Long again")
    ns.CopyProfile("Copied")
    Equal(ns.ProfileName() .. " " .. Watched(P) .. " " .. Saved("pulsePick") .. " " .. Saved("pulseStyle"),
        "Copied 5 Barkskin,Bash,Walk on Air,family:healing,slot:13 Bash", "a copy takes your ticks and Long")
    ns.SetPulsePick("Barkskin", false)
    ns.UseProfile(own)
    Equal(tostring(Profile("pulsePick").Barkskin) .. " " .. Watched(P), "true 5", "unticking in the copy leaves your own alone")
    Equal(select(2, ns.RenameProfile("Mine")) .. " " .. ns.ProfileName() .. " " .. Watched(P), "Renamed to Mine. Mine 5", "renamed, ticks kept")
    ns.RenameProfile(own)
    -- In a fight, profiles never change.
    H.lockdown = true
    Equal(select(2, ns.UseProfile("Copied")) .. " " .. ns.ProfileName(), "Profiles can't change in combat. " .. own, "not in a fight")
    H.lockdown = false
    -- Another character: its own profile; then everyone on one.
    local saved = ForeverEnhancedCooldownPulseDB
    H.character = { guid = "Player-1-0002", name = "Mirel", surname = "Ashdown", realm = "Zephras", class = "Mage", classFile = "MAGE" }
    local alt = H.Start(saved)
    Equal(alt.ProfileName() .. " | " .. Saved("pulsePick"), "Mirel Ashdown (Mage) - Zephras | ", "another character: its own, empty, named with its surname")
    alt.UseProfile(own)
    alt.UseOnAll()
    Equal(tostring(alt.OnAll(own)) .. " " .. tostring(saved.everyone), "true " .. own, "one profile on all characters")
    H.character = { guid = "Player-1-0003", name = "Newt", realm = "Zephras", class = "Priest", classFile = "PRIEST" }
    local fresh = H.Start(saved)
    Equal(fresh.ProfileName(), own, "a new character loads it too")
    -- Delete: asks first in the window (ProfileMenu.lua); here, the rules.
    local ok, why = fresh.DeleteProfile(own)
    Equal(tostring(ok) .. " " .. why, "true Deleted " .. own .. ". You're now on Newt (Priest) - Zephras.",
        "deleting the profile you're on leaves you on a new one of your own")
    Equal(tostring(saved.everyone) .. " " .. tostring(saved.profiles[own]), "nil nil", "gone for everyone")
    for _, name in ipairs({ "Copied", "Empty" }) do fresh.DeleteProfile(name) end
    H.character = { guid = "Player-1-0001", name = "Zriel", realm = "Zephras", class = "Druid", classFile = "DRUID" }
    Equal(H.Problems(), "", "no errors from profiles")
end

-- Kept over a reload; anything wrong falls back ---------------------------------------------------------

do
    local first = H.Start(nil)
    first.ShowWindow()
    local fp = FECPFrame.pages.pulse
    RowFor(fp, "Barkskin").check:Click()
    RowFor(fp, "Bash").check:Click()
    first.SetPulseStyle("Barkskin", "long")
    fp.sound.buttons[3]:Click()
    fp.slider.pulseSize:Choose(400)
    first.Set("pulseLongSize", 448)
    fp.master:Click()
    fp.master:Click()
    local saved = ForeverEnhancedCooldownPulseDB
    local again = H.Start(saved)
    local n, kept = again.Pulse:Watchers()
    Equal(tostring(again.Get("pulse")) .. " " .. again.Get("pulseSize") .. " " .. again.Get("pulseSound") .. " " .. again.Get("pulseLongSize")
        .. " | " .. n .. " " .. tostring(kept.Barkskin ~= nil) .. " " .. again.Pulse.editing .. " " .. again.Pulse:StyleOf("Barkskin"),
        "true 400 chime 448 | 2 true quick long", "on, its choices and what's ticked, all kept; Edit back on Quick")
    -- Just logged in: quiet, then it works, in its style.
    H.Environment()
    local quiet = H.Load(saved)
    H.Tick(quiet)
    local _, list = quiet.Pulse:Watchers()
    H.Done(list.Barkskin.cooldown)
    Equal(tostring(quiet.Pulse:Showing()), "nil", "no pulse as you log in")
    H.clock = H.clock + 5
    H.Done(list.Barkskin.cooldown)
    Equal(Now(quiet.Pulse) .. " " .. S[quiet.Pulse.frame].width, "Barkskin long 448", "after that, it pulses, still Long")

    local bad = H.Start({ pulse = "yes", pulseSize = 9999, pulseTime = 1, pulseSeeThrough = -5, pulseGrow = 300, pulseBorder = "pink",
        pulseSound = 3, pulseLongSize = 30, pulseLongTime = 51, pulseLongSound = "horn", pulseX = 1e9, pulseY = 0 / 0,
        pulseShadow = "no", pulseItems = 1, pulseMaster = "on", accent = "pink", minimap = 0, minimapAngle = 400, helpSeen = "yes",
        profiles = { [5] = {}, Broken = "x", Fine = { pulsePick = { Barkskin = true, Bash = "yes", [3] = true, [""] = true },
            pulseStyle = { Barkskin = "long", Bash = "LONG", [5] = "long", Moonfire = true } } },
        chars = { [7] = "Fine", ["Player-1-0001"] = "Fine" }, everyone = "Gone" })
    Equal(tostring(bad.Get("pulse")) .. " " .. bad.Get("pulseSize") .. " " .. bad.Get("pulseTime") .. " " .. bad.Get("pulseSeeThrough")
        .. " " .. bad.Get("pulseGrow") .. " " .. bad.Get("pulseBorder") .. " " .. bad.Get("pulseSound") .. " | " .. bad.Get("pulseLongSize")
        .. " " .. bad.Get("pulseLongTime") .. " " .. bad.Get("pulseLongSound") .. " | " .. bad.Get("pulseX") .. " " .. bad.Get("pulseY") .. " "
        .. tostring(bad.Get("pulseShadow")) .. " " .. tostring(bad.Get("pulseItems")) .. " " .. tostring(bad.Get("pulseMaster")) .. " | "
        .. bad.Get("accent") .. " " .. tostring(bad.Get("minimap")) .. " " .. bad.Get("minimapAngle"),
        "true 272 10 80 135 thin none | 400 25 none | 0 0 true true false | purple true 288",
        "anything wrong in the saved settings reads as the default")
    local db = ForeverEnhancedCooldownPulseDB
    local names = {}
    for name in pairs(db.profiles) do names[#names + 1] = tostring(name) end
    table.sort(names)
    Equal(table.concat(names, ",") .. " | " .. tostring(db.chars[7]) .. " " .. tostring(db.everyone) .. " " .. tostring(db.helpSeen) .. " | "
        .. Saved("pulsePick") .. " | " .. Saved("pulseStyle"), "Fine | nil nil nil | Barkskin | Barkskin",
        "broken profiles and characters dropped, only proper entries kept: spells by name, Long only as long")
    Equal(H.Problems(), "", "no errors from a reload")
end

-- Spells renamed by build 70425: ticks move over -----------------------------------------------------
-- A spell is ticked by its name, and build 70425 renamed the Skyborne's Read
-- Ley Line (Read Leyline) and the paladin's two Salvations. A tick or Long
-- saved under an old name moves over to the new one in every profile as
-- they load, so it pulses again; one ticked again since is kept once.

do
    H.Environment()
    H.Book({ { name = "General", items = { { name = "Attack", spellID = 6603 },
        { name = "Read Leyline", subName = "Racial", spellID = 1259705, iconID = 1 } } } })
    local function Keys(set)
        local keys = {}
        for key, value in pairs(set) do keys[#keys + 1] = key .. "=" .. tostring(value) end
        table.sort(keys)
        return table.concat(keys, ",")
    end
    local saved = { profiles = {
        Mine = { pulsePick = { ["Read Ley Line"] = true, Barkskin = true }, pulseStyle = { ["Read Ley Line"] = "long" } },
        Other = { pulsePick = { ["Read Ley Line"] = true, ["Read Leyline"] = true, ["Greater Blessing of Salvation"] = true },
            pulseStyle = { ["Blessing of Salvation"] = "long" } } },
        chars = { ["Player-1-0001"] = "Mine" } }
    local moved = H.Load(saved)
    H.Tick(moved)
    local profiles = ForeverEnhancedCooldownPulseDB.profiles
    Equal(Keys(profiles.Mine.pulsePick) .. " | " .. Keys(profiles.Mine.pulseStyle) .. " | " .. Keys(profiles.Other.pulsePick) .. " | "
        .. Keys(profiles.Other.pulseStyle), "Barkskin=true,Read Leyline=true | Read Leyline=long | Mass Salvation=true,Read Leyline=true"
        .. " | Salvation=long", "every profile's ticks and Long under the new names; one ticked again since kept once")
    local _, list = moved.Pulse:Watchers()
    Equal(tostring(list["Read Leyline"] ~= nil) .. " " .. moved.Pulse:StyleOf("Read Leyline"), "true long",
        "so Read Leyline pulses again, still Long")
    Equal(H.Problems(), "", "no errors from the renamed ticks")
    local db = ForeverEnhancedCooldownPulseDB
    H.Start(db)
    Equal(Keys(db.profiles.Mine.pulsePick) .. " | " .. Keys(db.profiles.Mine.pulseStyle), "Barkskin=true,Read Leyline=true | Read Leyline=long",
        "loaded again: nothing left to move")
end

-- Names Blizzard's notes gave for launch: ticks follow your spellbook ------------------------------------
-- Which name your game uses depends on its build and hotfixes, so a tick and
-- Long go to whichever your spellbook shows, either way, in every profile, and
-- the spell still pulses. Showing neither, nothing moves; showing both, they're
-- two spells.

do
    local function Keys(set)
        local keys = {}
        for key, value in pairs(set) do keys[#keys + 1] = key .. "=" .. tostring(value) end
        table.sort(keys)
        return table.concat(keys, ",")
    end
    local function Login(items, saved, asked)
        H.Environment()
        _G.GetSpellBaseCooldown = asked
        table.insert(items, 1, { name = "Attack", spellID = 6603 })
        H.Book({ { name = "General", items = items } })
        local ns = H.Load({ profiles = { Mine = { pulsePick = { [saved] = true, Barkskin = true }, pulseStyle = { [saved] = "long" } },
            Other = { pulsePick = { [saved] = true }, pulseStyle = {} } }, chars = { ["Player-1-0001"] = "Mine" } })
        H.Tick(ns)
        return ns, ForeverEnhancedCooldownPulseDB.profiles
    end
    local function Row(ns, name)
        ns.Set("pulse", true)
        ns.Pulse:Apply()
        local _, watchers = ns.Pulse:Watchers()
        for _, row in ipairs(ns.Pulse:Spells()) do
            if row.name == name then
                return string.format("%s %g %s %s", tostring(row.on), row.base, ns.Pulse:StyleOf(row.key), tostring(watchers[row.key] ~= nil))
            end
        end
        return "not listed"
    end
    local ns, profiles = Login({ { name = "Lightning Mastery", spellID = 16166, iconID = 1 } }, "Elemental Mastery")
    Equal(Row(ns, "Lightning Mastery") .. " | " .. Keys(profiles.Mine.pulsePick) .. " | " .. Keys(profiles.Mine.pulseStyle) .. " | " .. Keys(profiles.Other.pulsePick),
        "true 180 long true | Barkskin=true,Lightning Mastery=true | Lightning Mastery=long | Lightning Mastery=true",
        "saved by the old name, the game on the new: every profile's tick and Long go along")
    ns, profiles = Login({ { name = "Elemental Mastery", spellID = 16166, iconID = 1 } }, "Lightning Mastery")
    Equal(Row(ns, "Elemental Mastery") .. " | " .. Keys(profiles.Mine.pulsePick) .. " | " .. Keys(profiles.Other.pulsePick),
        "true 180 long true | Barkskin=true,Elemental Mastery=true | Elemental Mastery=true", "saved by the new name, the game on the old")
    ns = Login({ { name = "Totemic Call", spellID = 437009, iconID = 1 } }, "Totemic Projection")
    Equal(Row(ns, "Totemic Call"), "true 30 long true", "the same ID under the new name")
    ns = Login({ { name = "Totemic Projection", spellID = 437009, iconID = 1 } }, "Totemic Call")
    Equal(Row(ns, "Totemic Projection"), "true 30 long true", "and the other way")
    ns = Login({ { name = "Totemic Call", spellID = 1999999, iconID = 1 } }, "Totemic Projection", function(id) return id == 1999999 and 30000 or 0 end)
    Equal(Row(ns, "Totemic Call"), "true 30 long true", "a new ID: by its name, its cooldown asked of the game")
    ns, profiles = Login({ { name = "Unsealed Wrath", spellID = 1310735, isPassive = true } }, "Twist of Light")
    Equal(Keys(profiles.Mine.pulsePick), "Barkskin=true,Unsealed Wrath=true", "a passive's name is followed as well")
    ns, profiles = Login({}, "Lightning Mastery")
    Equal(Keys(profiles.Mine.pulsePick), "Barkskin=true,Lightning Mastery=true", "showing neither: as saved")
    ns, profiles = Login({ { name = "Elemental Mastery", spellID = 16166, iconID = 1 }, { name = "Lightning Mastery", spellID = 1999998, iconID = 1 } }, "Elemental Mastery")
    Equal(Keys(profiles.Mine.pulsePick), "Barkskin=true,Elemental Mastery=true", "showing both: two spells")
    _G.GetSpellBaseCooldown = nil
    Equal(H.Problems(), "", "no errors from the names that go either way")
end

-- A new spell learned: listed on the next frame, unticked ------------------------------------------

do
    H.Environment()
    H.Book({ { name = "General", items = { { name = "Attack", spellID = 6603 } } },
        { name = "Holy", items = { { name = "Smite", subName = "Rank 1", spellID = 585, iconID = 135924 } } } })
    local learner = H.Load(nil)
    local LP = learner.Pulse
    H.Tick(learner)
    H.clock = H.clock + 5
    learner.ShowWindow()
    local lp = FECPFrame.pages.pulse
    Equal(Rows(lp) .. " | " .. tostring(S[lp.empty].shown) .. " " .. S[lp.empty].text .. " | " .. S[lp.status].text,
        " | true None of your spells has a cooldown of its own yet. New ones show here as you learn them."
        .. " | Nothing to pulse yet: tick some below.", "no cooldowns yet: the list says new ones show as you learn them")
    table.insert(H.book[2].items, { name = "Power Word: Shield", subName = "Rank 1", spellID = 17, iconID = 135940 })
    local scans, redraws = H.Counting(learner.Spells, "Scan"), H.Counting(FECPFrame, "Refresh")
    Fire("SPELLS_CHANGED")
    Fire("SPELLS_CHANGED")
    Equal(Rows(lp):find("Power Word", 1, true), nil, "not until the next frame")
    H.Tick(learner)
    Equal(scans(true) .. " " .. redraws(true), "1 1", "two spellbook changes at once: one redraw, your spells read once, not again by the pulse")
    Equal(Rows(lp) .. " | " .. tostring(S[lp.empty].shown), "SPELLS | [ ] Power Word: Shield 4s Quick | false",
        "learned: listed on the next frame, unticked, Quick, its 4 s cooldown")
    Equal(Watched(LP), 0, "and not watched until it's ticked")
    RowFor(lp, "Power Word: Shield").check:Click()
    local n, watched = LP:Watchers()
    Equal(n .. " " .. S[lp.status].text, "1 1 cooldown pulses when it's ready.", "ticked: watched")
    H.Done(watched["Power Word: Shield"].cooldown)
    Equal(Now(LP), "Power Word: Shield quick", "and it pulses when it's ready")
    Finish(LP)
    -- A higher rank learned: the same row, at the new rank.
    table.insert(H.book[2].items, { name = "Power Word: Shield", subName = "Rank 2", spellID = 592, iconID = 135940 })
    Fire("PLAYER_LEVEL_UP")
    H.Tick(learner)
    Equal(Rows(lp) .. " " .. watched["Power Word: Shield"].spellID, "SPELLS | [x] Power Word: Shield 4s Quick 592",
        "a new rank: still one row, still ticked, now watching the new rank")
    -- Unlearned (talents reset): its row and its watcher go on the next
    -- frame, and its old cooldown ending says nothing.
    local old = watched["Power Word: Shield"].cooldown
    table.remove(H.book[2].items, 3)
    table.remove(H.book[2].items, 2)
    Fire("SPELLS_CHANGED")
    Equal(tostring(Rows(lp):find("Power Word", 1, true) ~= nil) .. " " .. Watched(LP), "true 1", "unlearned: not gone until the next frame")
    H.Tick(learner)
    H.clock = H.clock + 5
    H.Done(old)
    Equal(Rows(lp) .. " | " .. Watched(LP) .. " " .. tostring(old.watch) .. " " .. tostring(LP:Showing()),
        " | 0 nil nil", "unlearned: its row and watcher gone; its old cooldown ending: no pulse")
    Equal(tostring(Profile("pulsePick")["Power Word: Shield"]), "true", "still ticked should it be learned again")
    Equal(H.Problems(), "", "no errors from learning")
end

-- Two trinkets at once, or a trinket and a potion: a pulse each ---------------------------------

do
    local tns = H.Start(nil)
    local TP = tns.Pulse
    H.worn[13], H.worn[14] = 9999, 9998
    H.counts[118] = 1
    Fire("PLAYER_EQUIPMENT_CHANGED")
    H.Tick(tns)
    for _, key in ipairs({ "slot:13", "slot:14", "family:healing" }) do tns.SetPulsePick(key, true) end
    TP:Apply()
    local _, watching = TP:Watchers()
    Equal(tostring(watching["slot:13"] ~= nil) .. " " .. tostring(watching["slot:14"] ~= nil) .. " " .. tostring(watching["family:healing"] ~= nil),
        "true true true", "both trinkets and Healing Potions ticked: each watched")
    H.trinketCooldowns[13], H.trinketCooldowns[14] = { 200, 120, 1 }, { 200, 120, 1 }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(tns)
    H.Done(watching["slot:13"].cooldown)
    H.Done(watching["slot:14"].cooldown)
    local key, waiting = TP:Showing()
    Equal(key .. " " .. waiting, "slot:13 1", "two trinkets used together: each pulses, the second waiting its turn")
    TP:Next()
    Equal(tostring((TP:Showing())), "slot:14", "then the second trinket's own pulse")
    Finish(TP)
    H.trinketCooldowns[13], H.itemCooldown = { 400, 120, 1 }, { 400, 120, true }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(tns)
    H.clock = H.clock + 5
    H.Done(watching["slot:13"].cooldown)
    H.Done(watching["family:healing"].cooldown)
    key, waiting = TP:Showing()
    Equal(key .. " " .. waiting, "slot:13 1", "a trinket and a potion with the same cooldown: the trinket now, the potion next")
    TP:Next()
    Equal(tostring((TP:Showing())), "cd:400:120", "the potion's own pulse, keyed by the cooldown potions share")
    Finish(TP)
    -- A trinket that only gives stats has no use: not listed.
    H.worn[14] = 9997
    Fire("PLAYER_EQUIPMENT_CHANGED")
    H.Tick(tns)
    local function Keys()
        local keys = {}
        for _, entry in ipairs(TP:Items()) do keys[#keys + 1] = entry.key end
        return table.concat(keys, ",")
    end
    Equal(Keys(), "slot:13,family:healing", "a trinket with no use: not listed")
    -- Carrying a Minor Healing Potion: Healing Potions lists it, the bag
    -- item isn't listed again (each pulse is the family's).
    H.bag[1] = { itemID = 118, hyperlink = "|cffffffff|Hitem:118::|h[Minor Healing Potion]|h|r", iconFileID = 888 }
    tns.Spells:Scan()
    Equal(Keys(), "slot:13,family:healing", "a potion in your bags: once, as Healing Potions, not twice")
    tns.SetPulsePick("item:118", true)
    Equal(Keys(), "slot:13,family:healing,item:118", "ticked on its own (an older list): listed, so it can be unticked")
    tns.SetPulsePick("item:118", false)
    -- A class without mana has no Mana Potions row: one carried shows on its own.
    H.character.classFile = "WARRIOR"
    H.bag[1] = { itemID = 2455, hyperlink = "|cffffffff|Hitem:2455::|h[Minor Mana Potion]|h|r", iconFileID = 888 }
    H.counts[2455] = 1
    tns.Spells:Scan()
    Equal(Keys(), "slot:13,family:healing,item:2455", "a warrior's mana potion: no Mana Potions row, so its own")
    H.character.classFile = "DRUID"
    -- Lucky Charm ticked from your bags before you wore it, and as Trinket
    -- 1: its cooldown pulses once, as the slot's.
    H.bag[1] = { itemID = 9999, hyperlink = "|cff1eff00|Hitem:9999::|h[Lucky Charm]|h|r", iconFileID = 777 }
    H.counts[9999] = 1
    tns.Spells:Scan()
    tns.SetPulsePick("item:9999", true)
    TP:Apply()
    Equal(tostring(watching["slot:13"] ~= nil) .. " " .. tostring(watching["item:9999"] ~= nil), "true true",
        "the worn trinket ticked twice over: as Trinket 1, and as the item")
    H.trinketCooldowns[13], H.itemCooldown = { 600, 120, 1 }, { 600, 120, true }
    Fire("BAG_UPDATE_COOLDOWN")
    H.Tick(tns)
    H.clock = H.clock + 5
    H.Done(watching["slot:13"].cooldown)
    H.Done(watching["item:9999"].cooldown)
    key, waiting = TP:Showing()
    Equal(key .. " " .. waiting, "slot:13 0", "one trinket, ticked twice: one pulse, the slot's")
    Finish(TP)
    Equal(H.Problems(), "", "no errors from trinkets and potions")
end

-- Lighter: your bags alone only look at the items again; the list is read once ---------------
-- As Forever Enhanced Cooldown Manager 1.5.3's pulse, with no bars here.

do
    local hns = H.Start(nil)
    local HP, list = hns.Pulse, hns.Spells
    H.counts[118] = 2
    hns.SetPulsePick("family:healing", true)
    HP:Apply()
    local count, watching = HP:Watchers()
    Equal(count .. " " .. tostring(watching["family:healing"] and watching["family:healing"].itemID), "1 118",
        "Healing Potions watched, by the Minor one you carry")
    -- A bag change (looting, a potion): only the items looked at again.
    local calls, scans = H.Counting(HP, "Watched", "Spells", "Items", "Rebuild", "Restock", "Feed"), H.Counting(list, "Scan")
    Fire("BAG_UPDATE_DELAYED")
    Fire("BAG_UPDATE_DELAYED")
    local before = calls() .. " " .. scans()
    H.Tick(hns)
    Equal(before .. " | " .. calls(true) .. " | " .. scans(true), "0 0 0 0 0 0 0 | 0 0 0 0 1 1 | 0",
        "two bag changes: on the next frame the items looked at again once and every watcher fed; nothing listed or read again")
    -- Your last Minor drunk, a Lesser carried: the family moves on, and its
    -- pulse with it, its icon too (no bars here to move it on).
    local icon = C_Item.GetItemIconByID
    C_Item.GetItemIconByID = function(id) if id == 858 then return 135929 end return icon(id) end
    H.counts[118], H.counts[858] = 0, 1
    scans = H.Counting(list, "Scan")
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    local potion = watching["family:healing"]
    Equal(potion.itemID .. " " .. potion.icon .. " " .. scans(true), "858 135929 0", "the family moves on to the potion you carry, not read again")
    H.Done(potion.cooldown)
    Equal(Now(HP) .. " " .. S[HP.frame.art.texture].texture, "family:healing quick 135929", "and pulses with the Lesser one's icon")
    Finish(HP)
    -- In a fight the game may keep your counts secret: never compared, the family kept as it is.
    H.counts[223913] = H.SECRET
    H.counts[858], H.counts[118] = 0, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    Equal(tostring(potion.itemID), "858", "a count the game keeps secret: the family stays as it was")
    H.counts[223913] = nil
    C_Item.GetItemIconByID = icon
    -- Your spellbook (twice) and gear changed: read once, on the next frame.
    calls, scans = H.Counting(HP, "Watched", "Rebuild"), H.Counting(list, "Scan")
    Fire("SPELLS_CHANGED")
    Fire("SPELLS_CHANGED")
    Fire("PLAYER_EQUIPMENT_CHANGED")
    before = calls() .. " " .. scans()
    H.Tick(hns)
    Equal(before .. " | " .. calls(true) .. " " .. scans(true) .. " " .. potion.itemID, "0 0 0 | 1 1 1 118",
        "spells and gear changed: nothing until the next frame, then what's watched worked out again from one read")
    -- With /fecp open its list shows your bags: a bag change reads them again,
    -- what's watched is worked out again from that, and the window redrawn once.
    hns.ShowWindow()
    calls, scans = H.Counting(HP, "Restock", "Rebuild"), H.Counting(list, "Scan")
    local redraws = H.Counting(FECPFrame, "Refresh")
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    Equal(calls(true) .. " " .. scans(true) .. " " .. redraws(true), "1 1 1 1", "/fecp open, a bag change: read again once, worked out again, redrawn once")
    FECPFrame:Hide()
    -- A ticked bag item run out of while the list waits to be read again (the
    -- window opening, or the pulse taking over, before the next frame): still
    -- worked out again from the new read, so it's let go.
    local hearth = { itemID = 6948, hyperlink = "|cffffffff|Hitem:6948::|h[Hearthstone]|h|r", iconFileID = 134414 }
    H.bag[1], H.counts[6948] = hearth, 1
    list:Stale()
    hns.SetPulsePick("item:6948", true)
    HP:Apply()
    Equal(tostring(watching["item:6948"] ~= nil), "true", "a Hearthstone in your bags, ticked: watched")
    H.bag[1], H.counts[6948] = nil, 0
    Fire("BAG_UPDATE_DELAYED")
    list:Stale()
    H.Tick(hns)
    Equal(tostring(watching["item:6948"]), "nil", "run out of, the list waiting to be read again: let go, as a full rebuild does")
    -- Or read again since: the window opened before the next frame.
    H.bag[1], H.counts[6948] = hearth, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    Equal(tostring(watching["item:6948"] ~= nil), "true", "back in your bags: watched again")
    H.bag[1], H.counts[6948] = nil, 0
    Fire("BAG_UPDATE_DELAYED")
    hns.ShowWindow()
    H.Tick(hns)
    FECPFrame:Hide()
    Equal(tostring(watching["item:6948"]), "nil", "run out of, the list read again since (the window opened): let go too")
    -- Shut, run out of with nothing else changed: kept, but no pulse while you carry none.
    H.bag[1], H.counts[6948] = hearth, 1
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    H.bag[1], H.counts[6948] = nil, 0
    scans = H.Counting(list, "Scan")
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    H.clock = H.clock + 5
    H.Done(watching["item:6948"].cooldown)
    Equal(scans(true) .. " " .. tostring(HP:Showing()), "0 nil", "run out of, /fecp shut: not read again, and no pulse for it")
    -- Then /fecp glanced at, still with no bag change: the list is read
    -- again without it, while its watcher waits for your bags to change.
    -- Its cooldown ending still says nothing: no longer listed, it's asked
    -- about by its own ID.
    local kept = watching["item:6948"]
    hns.ShowWindow()
    FECPFrame:Hide()
    H.clock = H.clock + 5
    H.Done(kept.cooldown)
    Equal(tostring(kept == watching["item:6948"]) .. " " .. tostring(list:Find("item:6948")) .. " " .. tostring(HP:Showing()),
        "true nil nil", "run out of, then /fecp glanced at: no longer listed, still watched, and still no pulse for it")
    -- Or the list only waiting to be read again: the pulse's own look reads it, and the same.
    list:Stale()
    H.clock = H.clock + 5
    H.Done(kept.cooldown)
    Equal(tostring(HP:Showing()), "nil", "run out of, the list waiting to be read again: still no pulse for it")
    hns.SetPulsePick("item:6948", false)
    -- Every way of looking in the list reads it first while it's out of
    -- date, so none can see an old one; the tests' own List never does.
    local function FirstLook(look)
        list:Stale()
        local counted = H.Counting(list, "Scan")
        look(list)
        return counted(true)
    end
    Equal(FirstLook(function(s) s:Find("Barkskin") end) .. " " .. FirstLook(function(s) s:Fresh() end) .. " "
        .. FirstLook(function(s) s:List() end), "1 1 0", "out of date: Find and Fresh read the list first; List doesn't")
    list:Fresh()
    local read = list:Reads()
    local was = tostring(list:Changed(read))
    list:Stale()
    was = was .. " " .. tostring(list:Changed(read))
    list:Fresh()
    Equal(was .. " " .. tostring(list:Changed(read)) .. " " .. (list:Reads() - read) .. " " .. tostring(list:Changed(list:Reads())),
        "false true true 1 false", "Changed: since a read, waiting to be read, or read again since; not since the newest")
    -- Off, and /fecp shut: nothing watched, nothing listed, nothing read.
    hns.Set("pulse", false)
    HP:Apply()
    calls, scans = H.Counting(HP, "Watched", "Spells", "Items"), H.Counting(list, "Scan")
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP",
        "PLAYER_ENTERING_WORLD" }) do Fire(event) end
    H.Tick(hns)
    Equal((HP:Watchers()) .. " " .. calls(true) .. " " .. scans(true), "0 0 0 0 0", "the pulse off: nothing watched, nothing listed or read")
    Equal(H.Problems(), "", "no errors from the lighter pulse")
end

-- A loading screen: the list read again once, an open /fecp redrawn -------------------------------
-- As Forever Enhanced Cooldown Manager's list is after one.

do
    local hns = H.Start(nil)
    local HP, list = hns.Pulse, hns.Spells
    local scans = H.Counting(list, "Scan")
    Fire("PLAYER_ENTERING_WORLD")
    Fire("SPELLS_CHANGED")
    local before = scans()
    H.Tick(hns)
    Equal(before .. " " .. scans(true), "0 1", "a loading screen and a spell change: once")
    -- A ticked bag item run out of with /fecp shut is kept (only your bags
    -- changed); a loading screen reads the list again and lets it go.
    local _, watching = HP:Watchers()
    H.bag[1], H.counts[6948] = { itemID = 6948, hyperlink = "|cffffffff|Hitem:6948::|h[Hearthstone]|h|r", iconFileID = 134414 }, 1
    hns.SetPulsePick("item:6948", true)
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    Equal(tostring(watching["item:6948"] ~= nil), "true", "a Hearthstone picked up, ticked: watched")
    H.bag[1], H.counts[6948] = nil, 0
    Fire("BAG_UPDATE_DELAYED")
    H.Tick(hns)
    local kept = tostring(watching["item:6948"] ~= nil)
    scans = H.Counting(list, "Scan")
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(hns)
    Equal(kept .. " " .. tostring(watching["item:6948"]) .. " " .. scans(true), "true nil 1",
        "run out of, /fecp shut: kept until a loading screen, which reads the list once and lets it go")
    -- /fecp open on the Cooldown pulse page: read again once, redrawn once.
    hns.ShowWindow()
    FECPFrame:Select("pulse")
    scans = H.Counting(list, "Scan")
    local redraws = H.Counting(FECPFrame, "Refresh")
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(hns)
    Equal(scans(true) .. " " .. redraws(true), "1 1", "a loading screen with /fecp open: read again once, redrawn once")
    FECPFrame:Hide()
    -- The pulse off and /fecp shut: nothing read.
    hns.Set("pulse", false)
    HP:Apply()
    scans = H.Counting(list, "Scan")
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(hns)
    Equal(scans(true), "0", "a loading screen, the pulse off and /fecp shut: nothing read")
    Equal(H.Problems(), "", "no errors from a loading screen")
end

-- The first read of the list: trinkets too, whatever looks first ---------------------------------

do
    H.Environment()
    H.worn[13] = 9999
    local off = H.Load({ pulse = false })
    H.Tick(off)
    local keys = {}
    local reads = off.Spells:Reads()
    for _, entry in ipairs(off.Pulse:Items()) do keys[#keys + 1] = entry.key end
    Equal(reads .. " " .. table.concat(keys, ",") .. " " .. off.Spells:Reads(), "0 slot:13 1",
        "off: never read at login; the items asked for first read it once, the trinket and all")
    Equal(H.Problems(), "", "no errors from the first read")
end

-- Procs: a pulse the moment one lands ---------------------------------------------------------------
-- Procs too lists your class's procs to tick, each Quick or Long. Your buffs
-- are secret in a fight and the addon never reads one: the game's own aura
-- container gets a slot per proc ticked, told its buff's IDs out of a
-- fight, whose icon is the pulse's look, every texture see-through, with one
-- animation group handed over for the game to play as the icon comes into
-- sight. The mock container does as the game does (Harness.lua H.Container
-- and H.Auras). The same checks as Forever Enhanced Cooldown Manager's.

do
    local MANAGER = "ForeverEnhancedCooldownManager"
    -- A mage logged in with these settings, the window open on the page.
    -- shown: how the game takes a handed animation (H.shownAnimations);
    -- bare: a game without the containers; manager: Forever Enhanced
    -- Cooldown Manager on the link first, its pulse on.
    local function Mage(saved, shown, bare, manager)
        H.Environment()
        H.shownAnimations = shown
        if bare then _G.CustomAuraContainerSlotDefaultOptions = nil end
        H.character.class, H.character.classFile = "Mage", "MAGE"
        if manager then
            assert(loadfile("Link.lua"))(MANAGER, {})
            ForeverPulseLink:Register(MANAGER, { name = "Forever Enhanced Cooldown Manager", rank = 2,
                IsOn = function() return manager.on end, Refresh = function() end })
            H.addOns[MANAGER] = true
        end
        local mns = H.Load(saved)
        H.Tick(mns)
        H.clock = H.clock + 5
        mns.ShowWindow()
        FECPFrame:Select("pulse")
        return mns, FECPFrame.pages.pulse
    end
    -- The pulse's container: the one with proc slots.
    local function Box()
        for _, box in ipairs(H.containers) do
            if S[box].slots.p1 then return box end
        end
    end
    -- The page's proc rows: ticked or not, name, key, icon and style.
    local function Procs(at)
        local out = {}
        for _, row in ipairs(at.rows) do
            if S[row].shown and row.proc then
                out[#out + 1] = (row.check.checked and "[x] " or "[ ] ") .. S[row.name].text .. " " .. row.key .. " "
                    .. tostring(S[row.icon].texture) .. " " .. (row.style.selected == "long" and "Long" or "Quick")
            end
        end
        return table.concat(out, " | ")
    end
    -- What a slot was told: its filter, on or off, and its buff IDs (any other filter named).
    local function Told(slot)
        if not slot then return "no slot" end
        local ids, other = {}, {}
        for key, value in pairs(slot.filters or {}) do
            if key == "includeSpellIDs" then
                for id in pairs(value) do ids[#ids + 1] = id end
            else
                other[#other + 1] = key
            end
        end
        table.sort(ids)
        return slot.filter .. " " .. tostring(slot.enabled) .. " " .. table.concat(ids, ",") .. (#other > 0 and (" +" .. table.concat(other, ",")) or "")
    end
    -- A texture's animations in the group: each fade's from, to, start and
    -- length, then the grow's sizes, start, length, easing and middle (each
    -- number to three places, trailing zeros off).
    local function N(v) return (("%.3f"):format(v):gsub("%.?0+$", "")) end
    local function Fades(group, target)
        local out = {}
        for _, anim in ipairs({ group:GetAnimations() }) do
            if anim:GetTarget() == target then
                if S[anim].kind == "Alpha" then
                    out[#out + 1] = N(Last(anim, "SetFromAlpha")) .. ">" .. N(Last(anim, "SetToAlpha")) .. " @" .. N(Last(anim, "SetStartDelay"))
                        .. " for " .. N(Last(anim, "SetDuration"))
                else
                    local origin = S[anim].last.SetOrigin
                    out[#out + 1] = S[anim].kind .. " grow " .. N(Last(anim, "SetScaleFrom")) .. ">" .. N(Last(anim, "SetScaleTo")) .. " @"
                        .. N(Last(anim, "SetStartDelay")) .. " for " .. N(Last(anim, "SetDuration")) .. " " .. tostring(Last(anim, "SetSmoothing"))
                        .. " " .. origin[1] .. " " .. N(origin[2]) .. " " .. N(origin[3])
                end
            end
        end
        return table.concat(out, ", ")
    end
    local function Line(lns) return tostring(lns.DebugReport():match("Proc pulse:[^\n]*")) end
    local function Spot(control) local p = S[control].points[1]; return p[1] .. " " .. p[2] .. " " .. p[3] end
    -- Time passing: the clock on, then the timers waiting (one waiting
    -- longer queues itself again, for the next).
    local function Pass(seconds)
        H.clock = H.clock + seconds
        H.RunTimers()
    end
    -- A container's proc slots: their groups' plays in all, and whether an
    -- icon showing is in sight (shown, and nothing it sits in see-through).
    local function Plays(box)
        local count = 0
        for _, s in pairs(S[box].slots) do
            for _, g in ipairs(S[s.button].shownAnimations) do count = count + S[g].plays end
        end
        return count
    end
    local function Seen(box)
        for _, s in pairs(S[box].slots) do
            if S[s.button].shown and H.InSight(s.button) then return true end
        end
        return false
    end
    -- What the game does and shows after something: whether the container
    -- looked at all your buffs afresh on its next frame, how many pulses it
    -- played, whether one is seen then, just before `wait` seconds are up,
    -- and just after.
    local function Replay(box, what, wait)
        local plays = Plays(box)
        what()
        local now = tostring(H.Refresh()) .. " " .. (Plays(box) - plays) .. " " .. tostring(Seen(box))
        Pass(wait - .1)
        local before = tostring(Seen(box))
        Pass(.2)
        return now .. " " .. before .. " " .. tostring(Seen(box))
    end

    -- Off by default: the tick, free, under Trinkets and potions too; no container, no Procs in the list.
    local mns, mpage = Mage({ notesSeen = "dev", helpSeen = true })
    local MP = mns.Pulse
    Equal(tostring(mns.Get("pulseProcs")) .. " " .. tostring(mpage.procs.checked) .. " " .. tostring(mpage.procs.usable) .. " " .. #H.containers
        .. " " .. tostring(Rows(mpage):find("PROCS", 1, true)) .. " | " .. S[mpage.procs.text].text .. " | " .. Note(mpage.procs),
        "false false true 0 nil | Procs too | Your class's procs, like Clearcasting or Missile Barrage: a pulse the moment one lands, in a"
        .. " fight too.",
        "off by default: its tick free, saying what it does, not marked experimental; no container made, no Procs in the list")
    Equal(Spot(mpage.items) .. " | " .. Spot(mpage.procs) .. " | " .. Spot(mpage.volume) .. " | " .. S[mpage.options].height .. " "
        .. S[mpage.look].height, "TOPLEFT 312 -94 | TOPLEFT 312 -116 | TOPLEFT 312 -138 | 156 130",
        "right under Trinkets and potions too, Master volume moved down, the options taller and the walkthrough's part with them")

    -- On, for a mage: his four procs by name, each keyed by its buff's ID.
    mpage.procs:Click()
    local rows = Rows(mpage)
    Equal(tostring(mns.Get("pulseProcs")) .. " " .. #H.containers .. " | " .. Procs(mpage) .. " | " .. S[mpage.status].text .. " | "
        .. tostring(rows:find("SPELLS", 1, true) < rows:find("PROCS", 1, true)),
        "true 0 | [ ] Clearcasting proc:12536 136170 Quick | [ ] Fingers of Frost proc:400670 236227 Quick | [ ] Heating Up proc:400625 236218"
        .. " Quick | [ ] Missile Barrage proc:400589 236221 Quick | Nothing to pulse yet: tick some below. | true",
        "ticked on: the mage's procs under the spells, by name, each keyed by its first buff's ID with its icon, unticked and Quick; still no container")
    local barrage = RowFor(mpage, "proc:400589")
    Equal(S[barrage.long].text .. "| " .. Note(barrage.check) .. " | " .. Note(barrage.style.buttons[2]),
        "| Tick to pulse when Missile Barrage lands. | Once ticked, Missile Barrage pulses Quick. Click for Long. Each style has"
        .. " its own size, time and sound, set under Edit above. Procs play their sound only with Sound on procs ticked.",
        "no cooldown beside it; its tick and switch say what they do, a proc's sound only with Sound on procs")

    -- Ticked: the container, made now, and slot p1 told Missile Barrage's two buffs.
    barrage.check:Click()
    local box = Box()
    local slot = box and S[box].slots.p1
    local made = 0
    for _ in pairs(box and S[box].slots or {}) do made = made + 1 end
    Equal(tostring(box ~= nil) .. " " .. #H.containers .. " " .. tostring(S[box].template) .. " " .. tostring(S[box].parent == UIParent) .. " "
        .. tostring(S[box].unit) .. " " .. tostring(S[box].preview) .. " " .. tostring(Last(box, "SetFrameStrata")) .. " "
        .. tostring(Last(box, "EnableMouse")) .. " | " .. made .. " " .. Told(slot) .. " | " .. Saved("pulsePick") .. " | " .. S[mpage.status].text,
        "true 1 CustomAuraContainerTemplate true player false HIGH false | 1 HELPFUL true 400589,1326083 | proc:400589 | 1 proc pulses as it lands.",
        "ticked: one container of the game's, the player's, high up, no mouse, no Edit Mode stand-ins; one slot for your buffs told both IDs, on")
    Equal((Note(RowFor(mpage, "proc:400589").check)), "Untick to leave Missile Barrage out.", "ticked, its row says how to leave it out")
    -- Made and told its proc, the game looks at all your buffs afresh: the
    -- container see-through for the cooldown pulse's quiet and a Quick
    -- pulse (2 and 1 seconds, and a moment), then seen again.
    do
        local made = tostring(S[box].full) .. " " .. S[box].alpha .. " " .. tostring(Line(mns):match("hushed %d+, hush refused %a+"))
        H.Refresh({})
        Pass(MP.QUIET + 1.15)
        local hushed = S[box].alpha
        Pass(.2)
        Equal(made .. " | " .. hushed .. " " .. S[box].alpha, "true 0 hushed 1, hush refused no | 0 1",
            "made and told: the game will look afresh, so it's hushed (the debug line counts it) for the quiet and a Quick pulse, then seen again")
    end

    -- Its look: on the addon's own frame, no mouse anywhere, the pulse's icon
    -- given as the game's, every texture see-through, one group handed over.
    local button = slot.button
    local holder = S[button].all
    local icon = slot.supplied.SetIcon
    local art = S[icon].parent
    local group = S[button].shownAnimations[1]
    local at = S[holder].points[1]
    Equal(tostring(Last(button, "EnableMouse")) .. " " .. tostring(Last(art, "EnableMouse")) .. " " .. tostring(Last(holder, "EnableMouse")) .. " "
        .. tostring(S[holder].parent == UIParent) .. " " .. tostring(S[art].all == button) .. " " .. tostring(icon == art.texture) .. " "
        .. tostring(S[art].parent == button) .. " | " .. table.concat({ at[1], tostring(at[2] == UIParent), at[3], at[4], at[5] }, " ") .. " "
        .. S[holder].width .. "x" .. S[holder].height .. " | " .. #S[button].shownAnimations,
        "false false false true true true true | CENTER true CENTER 0 0 272x272 | 1",
        "the game's icon over the addon's frame in the pulse's spot at Quick's size, the pulse's icon given as its own, no mouse on any; one group handed")
    local anims, targets, textures, inside, unseen, scripted = { group:GetAnimations() }, {}, 0, 0, 0, 0
    for _, region in ipairs({ group, art, button, holder }) do
        if next(S[region].scripts) then scripted = scripted + 1 end
    end
    for _, anim in ipairs(anims) do
        if next(S[anim].scripts) then scripted = scripted + 1 end
        local target = anim:GetTarget()
        if not targets[target] then
            targets[target] = true
            if S[target].kind == "Texture" then textures = textures + 1 end
            if H.Inside(target, button) then inside = inside + 1 end
            if S[target].alpha == 0 then unseen = unseen + 1 end
            if next(S[target].scripts) then scripted = scripted + 1 end
        end
    end
    Equal(#anims .. " animations, " .. textures .. " textures, " .. inside .. " inside, " .. unseen .. " see-through, " .. scripted .. " scripts | "
        .. tostring(S[group].handed) .. " " .. tostring(S[group].parent == art),
        "84 animations, 21 textures, 21 inside, 21 see-through, 0 scripts | true true",
        "the icon, its border's four strips and the shadow's sixteen: each a texture inside the game's icon, see-through until it plays,"
        .. " four animations each; no scripts on anything")
    Equal(Fades(group, icon), "0>0.1 @0 for 0.15, 0.1>0.1 @0.15 for 0.3, 0.1>0 @0.45 for 0.55, Scale grow 1>1.35 @0 for 1 OUT CENTER 0 0",
        "the icon: in fast to the pulse's opacity, held, out, growing to Grows to over Quick's time from its middle, quickly at first")
    Equal(Fades(group, art.border[1]):match("Scale.*$") .. " | " .. Fades(group, art.border[4]):match("Scale.*$") .. " | "
        .. Fades(group, art.shadow[1][3]):match("Scale.*$") .. " | " .. Fades(group, art.shadow[4][2]):match("Scale.*$"),
        "Scale grow 1>1.35 @0 for 1 OUT CENTER 0 -137 | Scale grow 1>1.35 @0 for 1 OUT CENTER -137 0 | Scale grow 1>1.35 @0 for 1 OUT CENTER 140 0"
        .. " | Scale grow 1>1.35 @0 for 1 OUT CENTER 0 152",
        "each ring's strips grow from the icon's middle: the border's top and right, the shadow's first left and last bottom")
    -- Its look runs only as the addon adds the slot: called again by the game later, it does nothing.
    local stray = H.New("Button")
    local objects = #H.objects
    slot.options.initializeFrame(stray)
    Equal(H.Calls(stray, "EnableMouse") .. " " .. (#H.objects - objects) .. " " .. tostring(rawget(stray, "art")), "0 0 nil",
        "the look, run outside the addon adding its slot: nothing made, nothing touched")

    -- The game plays it as the proc lands; not again while it's up; again once it's gone and back.
    H.Auras({ { id = 400589 } })
    local landed = S[group].plays .. " " .. tostring(S[button].shown) .. " " .. tostring(S[group].playing) .. " " .. tostring(Seen(box))
    H.Auras({ { id = 400589 }, { id = 12536 } })
    local still = S[group].plays
    H.Auras({ { id = 12536 } })
    local gone = S[group].plays .. " " .. tostring(S[button].shown) .. " " .. tostring(S[group].playing)
    H.Auras({ { id = 400589, harmful = true } })
    local harmful = S[group].plays .. " " .. tostring(S[button].shown)
    H.Auras({ { id = 1326083 } })
    Equal(landed .. " | " .. still .. " | " .. gone .. " | " .. harmful .. " | " .. S[group].plays .. " | " .. H.addonCalls .. " "
        .. tostring(MP:Showing()) .. " " .. #H.sounds,
        "1 true true true | 1 | 1 false false | 1 false | 2 | 0 nil 0",
        "Missile Barrage lands: it pulses, seen; still up: not again; gone: stopped; a debuff of its ID: nothing; back (its other buff): again."
        .. " None of the addon's code ran, and the cooldown pulse and its sounds untouched")

    -- Still up (its other buff), the game would replay it each time it
    -- looks at all your buffs afresh. Each time it does, unseen: hushed for
    -- a Quick pulse (and the quiet after a loading screen or a change to
    -- the slots), then seen again. A fight starting (UNIT_FLAGS) and
    -- ending, in the fight only its see-through changed; your PvP flag
    -- (UNIT_FACTION); a loading screen (its full aura update); the
    -- interface back after Alt+Z; Heating Up ticked, the slots told again
    -- (Missile Barrage moves to the second, after Heating Up by name), and
    -- unticked. The same checks as Forever Enhanced Cooldown Manager's.
    local quick, quiet = MP:Seconds("quick") + .25, MP.QUIET + MP:Seconds("quick") + .25
    do
        local calls = H.containerCallsInCombat
        local fight = Replay(box, function()
            H.Combat(true)
            H.Fire("UNIT_FLAGS", "player")
        end, quick)
        local told = H.containerCallsInCombat - calls
        local ended = Replay(box, function()
            H.Combat(false)
            H.Fire("UNIT_FLAGS", "player")
        end, quick)
        local faction = Replay(box, function() H.Fire("UNIT_FACTION", "player") end, quick)
        local loading = Replay(box, function()
            H.Fire("PLAYER_ENTERING_WORLD")
            H.Fire("UNIT_AURA", "player", { isFullUpdate = true })
        end, quiet)
        local altZ = Replay(box, function()
            H.Interface(false)
            H.Interface(true)
        end, quick)
        local heating = Replay(box, function() RowFor(mpage, "proc:400625").check:Click() end, quiet)
        local second = Told(S[box].slots.p2)
        local unticked = Replay(box, function() RowFor(mpage, "proc:400625").check:Click() end, quiet)
        Equal(table.concat({ fight, told, ended, faction, loading, altZ, heating, second, unticked }, " | "),
            "true 1 false false true | 0 | true 1 false false true | true 1 false false true | true 1 false false true | true 1 false false true"
            .. " | true 1 false false true | HELPFUL true 400589,1326083 | true 1 false false true",
            "Missile Barrage up: the game replays it as a fight starts and ends, your PvP flag changes, after a loading screen, Alt+Z,"
            .. " and Heating Up ticked and unticked; each time unseen, for as long as it lasts, then seen again; in the fight nothing told the game")
        -- Not for your target's flags, nor when nothing changed on the page.
        local hushes = Line(mns):match("hushed %d+")
        local target = Replay(box, function() H.Fire("UNIT_FLAGS", "target") end, quick)
        local same = Replay(box, function() MP:Apply() end, quick)
        Equal(target .. " | " .. same .. " | " .. tostring(Line(mns):match("hushed %d+") == hushes) .. " " .. #H.printed,
            "false 0 true true true | false 0 true true true | true 0",
            "your target's flags, or the page applied with nothing new: the game doesn't look afresh, nothing hushed, nothing printed")
    end

    -- Moved, Long, and the look both styles share: the frame and the animations follow.
    mns.Set("pulseX", 50)
    mns.Set("pulseY", -30)
    MP:Apply()
    at = S[holder].points[1]
    Equal(table.concat({ at[1], tostring(at[2] == UIParent), at[3], at[4], at[5] }, " "), "CENTER true CENTER 50 -30", "moved: its frame follows")
    Switch(RowFor(mpage, "proc:400589"), "long")
    Equal(Saved("pulseStyle") .. " " .. S[holder].width .. " " .. tostring(S[box].slots.p1 == slot) .. " " .. #S[button].shownAnimations .. " | "
        .. Fades(group, icon) .. " | " .. Fades(group, art.border[1]):match("CENTER.*$") .. " | " .. tostring(Line(mns):match("retune refused %a+")),
        "proc:400589 400 true 1 | 0>0.1 @0 for 0.375, 0.1>0.1 @0.375 for 0.75, 0.1>0 @1.125 for 1.375, Scale grow 1>1.35 @0 for 2.5 OUT CENTER 0 0"
        .. " | CENTER 0 -201.5 | retune refused no",
        "Long: saved by its key, the same slot at Long's size and time, its rings from the middle of the bigger icon, retuned with no refusal")
    mns.Set("pulseSeeThrough", 40)
    mns.Set("pulseGrow", 150)
    MP:Apply()
    Equal(Fades(group, icon), "0>0.55 @0 for 0.375, 0.55>0.55 @0.375 for 0.75, 0.55>0 @1.125 for 1.375, Scale grow 1>1.5 @0 for 2.5 OUT CENTER 0 0",
        "See-through and Grows to: the fades reach the pulse's opacity, the grow its size")
    Switch(RowFor(mpage, "proc:400589"), "quick")

    -- In a fight: nothing told the game until it ends.
    H.lockdown = true
    local calls = H.containerCallsInCombat
    RowFor(mpage, "proc:400589").check:Click()
    RowFor(mpage, "proc:400625").check:Click()
    Equal((H.containerCallsInCombat - calls) .. " " .. Told(S[box].slots.p1) .. " | " .. tostring(Line(mns):match("pending %a+")),
        "0 HELPFUL true 400589,1326083 | pending true", "Missile Barrage unticked and Heating Up ticked in a fight: nothing told the game, it waits")
    H.Combat(false)
    Equal(Told(S[box].slots.p1) .. " " .. S[holder].width .. " | " .. tostring(Line(mns):match("pending %a+")), "HELPFUL true 400625 272 | pending false",
        "as the fight ends: the slot told Heating Up, at Quick's size")

    -- Unticked, the pulse off, or running in Forever Enhanced Cooldown Manager: switched off.
    RowFor(mpage, "proc:400625").check:Click()
    local unticked = Told(S[box].slots.p1)
    RowFor(mpage, "proc:400625").check:Click()
    mpage.master:Click()
    local off = Told(S[box].slots.p1)
    mpage.master:Click()
    local again = Told(S[box].slots.p1)
    assert(loadfile("Link.lua"))(MANAGER, {})
    ForeverPulseLink:Register(MANAGER, { name = "Forever Enhanced Cooldown Manager", rank = 2,
        IsOn = function() return true end, Refresh = function() end })
    local there = Told(S[box].slots.p1)
    ForeverPulseLink.owners[MANAGER] = nil
    ForeverPulseLink:Notify(MANAGER)
    local back = Told(S[box].slots.p1)
    mpage.procs:Click()
    local procsOff = Told(S[box].slots.p1) .. " " .. tostring(Rows(mpage):find("PROCS", 1, true))
    mpage.procs:Click()
    Equal(table.concat({ unticked, off, again, there, back, procsOff, Told(S[box].slots.p1) }, " | "),
        "HELPFUL false 400625 | HELPFUL false 400625 | HELPFUL true 400625 | HELPFUL false 400625 | HELPFUL true 400625 | HELPFUL false 400625 nil"
        .. " | HELPFUL true 400625", "switched off unticked, with the pulse off, while it runs in Forever Enhanced Cooldown Manager, and with"
        .. " Procs too unticked; on again each time it's back")

    -- /fecp debug: one line, with the hushes and whether the game keeps each ticked proc secret.
    Equal((Line(mns):gsub("hushed %d+", "hushed N")), "Proc pulse: ticked 1, on true, game can true | slots made 2, on 1, taken 2/2,"
        .. " retune refused no | pending false | hushed N, hush refused no | secret: Heating Up false | error none",
        "the debug line: ticked, on, two slots made (Heating Up was ticked beside Missile Barrage) and the game took both, hushed with no"
        .. " refusal, and Heating Up isn't secret")
    H.spellAurasSecret[400625] = true
    local secret = Line(mns):match("secret: [^|]*")
    H.spellAurasSecret[400625] = H.SECRET
    Equal(secret .. "| " .. Line(mns):match("secret: [^|]*"), "secret: Heating Up true | secret: Heating Up ? ",
        "secret, and an answer that's secret itself: unknown")

    -- A retune the game refuses: the frame still sized, the change waits for a reload, nothing printed.
    for _, anim in ipairs(anims) do rawset(anim, "SetDuration", function() error("forbidden aspect") end) end
    mns.Set("pulseSize", 304)
    MP:Apply()
    Equal(S[holder].width .. " " .. tostring(Line(mns):find("retune refused [^|]*forbidden aspect") ~= nil) .. " " .. #H.printed, "304 true 0",
        "a retune refused: its frame still sized, the debug line says so, no error")

    -- The game refusing the hush: Heating Up up, a fight's start replays it
    -- and it's seen, as before; the debug line says so, nothing printed.
    Pass(quiet)
    Pass(.2)
    H.Auras({ { id = 400625 } })
    rawset(box, "SetAlpha", function() error("forbidden aspect") end)
    local refused = Replay(box, function() H.Fire("UNIT_FLAGS", "player") end, quick)
    rawset(box, "SetAlpha", nil)
    Equal(refused .. " | " .. tostring(Line(mns):find("hush refused [^|]*forbidden aspect") ~= nil) .. " " .. #H.printed, "true 1 true true true | true 0",
        "the hush refused: the replay seen as before, the debug line says so, no error")
    Equal(H.Problems(), "", "no errors from proc pulses, nothing of the game's written on, no handed alpha set")

    -- A game that won't take the animation, or has none: no error, nothing shows, and the debug line says so.
    -- (Saved with Procs too on and Missile Barrage ticked, fresh each time.)
    local function Mine()
        return { notesSeen = "dev", helpSeen = true, pulseProcs = true, chars = { [H.character.guid] = "Mine" },
            profiles = { Mine = { pulsePick = { ["proc:400589"] = true } } } }
    end
    local results = {}
    for _, shown in ipairs({ "refuse", "none" }) do
        local sns = Mage(Mine(), shown)
        local sslot = S[Box()].slots.p1
        H.Auras({ { id = 400589 } })
        local line = Line(sns)
        results[#results + 1] = Told(sslot) .. " " .. #S[sslot.button].shownAnimations .. " " .. S[sslot.supplied.SetIcon].alpha .. " "
            .. tostring(line:match("taken %d/%d")) .. " " .. tostring(line:match("error none") == nil) .. " " .. #H.printed
    end
    Equal(table.concat(results, " | "), "HELPFUL true 400589,1326083 0 0 taken 0/1 true 0 | HELPFUL true 400589,1326083 0 0 taken 0/1 true 0",
        "refused, or no way to hand it: the slot still there and on, its icon see-through, the debug line says it wasn't taken, nothing printed")

    -- A game without the containers: the tick greyed, saying why; nothing made, even saved on.
    local bns, bpage = Mage(Mine(), nil, true)
    Equal(tostring(bpage.procs.checked) .. " " .. tostring(bpage.procs.usable) .. " " .. #H.containers .. " " .. Procs(bpage) .. "| " .. Note(bpage.procs)
        .. " | " .. tostring(Line(bns):match("game can %a+")) .. " | " .. S[bpage.status].text,
        "true false 0 | Your game can't show proc pulses. | game can false | Nothing to pulse yet: tick some below.",
        "no containers: Procs too greyed with why, no rows, nothing made")

    -- Forever Enhanced Cooldown Manager loaded and running: this addon makes
    -- no slot at all, its procs still listed; turned off there, this one
    -- takes over and its slot is told.
    local manager = { on = true }
    local fns, fpage = Mage(Mine(), nil, nil, manager)
    local waiting = #H.containers .. " " .. tostring(Line(fns):match("on %a+")) .. " " .. Procs(fpage) .. " | " .. S[fpage.status].text
    manager.on = false
    ForeverPulseLink:Notify(MANAGER)
    Equal(waiting .. " | " .. Told(Box() and S[Box()].slots.p1) .. " " .. tostring(Line(fns):match("on %a+")),
        "0 on false [ ] Clearcasting proc:12536 136170 Quick | [ ] Fingers of Frost proc:400670 236227 Quick | [ ] Heating Up proc:400625 236218 Quick"
        .. " | [x] Missile Barrage proc:400589 236221 Quick | Running in Forever Enhanced Cooldown Manager instead. | HELPFUL true 400589,1326083 on true",
        "with Forever Enhanced Cooldown Manager's pulse on: no container, no slot, here; turned off there: this one's slot told and on")
    -- Its older version (loaded, not on the link, its pulse saved on): the same.
    H.Environment()
    H.character.class, H.character.classFile = "Mage", "MAGE"
    H.Manager({ pulse = true })
    local ons = H.Load(Mine())
    H.Tick(ons)
    Equal(#H.containers .. " " .. tostring(Line(ons):match("on %a+")), "0 on false", "an older Forever Enhanced Cooldown Manager running: no slot either")
    H.Manager(nil)

    -- Logged in or reloaded with Missile Barrage up: its slot made on the
    -- first frame, the game shows it at once, unseen; seen again after the
    -- quiet and a Quick pulse.
    H.Environment()
    H.character.class, H.character.classFile = "Mage", "MAGE"
    local rns = H.Load(Mine())
    H.Tick(rns)
    local rbox = Box()
    local reload = Replay(rbox, function() H.current = { { id = 400589 } } end, quiet)
    Equal(reload .. " | " .. tostring(Line(rns):match("hushed %d+")), "true 1 false false true | hushed 1",
        "reloaded with Missile Barrage up: shown at once, unseen, for the quiet and a Quick pulse, then seen again")
    H.character.class, H.character.classFile = "Druid", "DRUID"
    Equal(H.Problems(), "", "no errors from proc pulses")
end

-- Sound on procs: the game plays each ticked proc's sound as it lands ------------------------------
-- Off until it's ticked. Each ticked proc's style's sound (none for a style
-- set to None) is told to the game for each of its buff's IDs, on you
-- (C_UnitAuras.AddAuraSound, a file for each sound): only once you're logged
-- in, never in a fight, only when what's wanted changed (every one of the
-- addon's removed first, then the new ones added), every call through
-- pcall. The IDs the game gives are saved, and let go of as the addon loads
-- next time. The mock game checks each call as the game does (Harness.lua
-- H.auraSounds). The same checks as Forever Enhanced Cooldown Manager's.

do
    local MANAGER = "ForeverEnhancedCooldownManager"
    -- A mage logged in with these settings, the window open on the page.
    -- how.api false: a game without aura sounds; how.bare: without the
    -- containers; how.manager: Forever Enhanced Cooldown Manager on the
    -- link first; how.beforeLogin: loaded, not logged in yet.
    local function Mage(saved, how)
        how = how or {}
        H.Environment()
        if how.bare then _G.CustomAuraContainerSlotDefaultOptions = nil end
        if how.api == false then _G.C_UnitAuras = nil end
        H.character.class, H.character.classFile = "Mage", "MAGE"
        if how.manager then
            assert(loadfile("Link.lua"))(MANAGER, {})
            ForeverPulseLink:Register(MANAGER, { name = "Forever Enhanced Cooldown Manager", rank = 2,
                IsOn = function() return how.manager.on end, Refresh = function() end })
            H.addOns[MANAGER] = true
        end
        local mns = H.Load(saved, how.beforeLogin)
        if how.beforeLogin then return mns end
        H.Tick(mns)
        H.clock = H.clock + 5
        mns.ShowWindow()
        FECPFrame:Select("pulse")
        return mns, FECPFrame.pages.pulse
    end
    -- Procs too on; Missile Barrage ticked Long, Long's sound Bell;
    -- Clearcasting ticked Quick, Quick's sound None. extra: more settings.
    local function Mine(extra)
        local saved = { notesSeen = "dev", helpSeen = true, pulseProcs = true, pulseLongSound = "bell", chars = { [H.character.guid] = "Mine" },
            profiles = { Mine = { pulsePick = { ["proc:400589"] = true, ["proc:12536"] = true }, pulseStyle = { ["proc:400589"] = "long" } } } }
        for key, value in pairs(extra or {}) do saved[key] = value end
        return saved
    end
    -- The game's aura sound calls after a mark: the removes (by ID: the
    -- order they go in doesn't matter), then the rest in order, and a
    -- remove after an add said so.
    local function Calls(mark)
        local removes, rest, late = {}, {}, false
        for i = (mark or 0) + 1, #H.auraSounds do
            local call = H.auraSounds[i]
            if call:find("^remove") then
                removes[#removes + 1] = call
                if #rest > 0 then late = true end
            else
                rest[#rest + 1] = call
            end
        end
        table.sort(removes, function(a, b) return tonumber(a:match("%d+")) < tonumber(b:match("%d+")) end)
        for _, call in ipairs(rest) do removes[#removes + 1] = call end
        return table.concat(removes, ", ") .. (late and " (a remove after an add)" or "")
    end
    local function Line(lns) return tostring(lns.DebugReport():match("Aura sounds:[^\n]*")) end
    local function Spot(control) local p = S[control].points[1]; return p[1] .. " " .. p[2] .. " " .. p[3] end
    local function Kept() return table.concat(ForeverEnhancedCooldownPulseDB.auraSoundIDs or { "none" }, ",") end
    local function Fought()
        for _, call in ipairs(H.auraSounds) do
            if call:find("fight") then return call end
        end
        return "none"
    end

    -- Off by default: its tick free, under Early resets too; procs ticked, but nothing told the game.
    local mns, mpage = Mage(Mine())
    local MP = mns.Pulse
    Equal(tostring(mns.Get("pulseProcSound")) .. " " .. tostring(mpage.procSound.checked) .. " " .. tostring(mpage.procSound.usable) .. " | "
        .. S[mpage.procSound.text].text .. " | " .. Note(mpage.procSound) .. " | " .. Spot(mpage.resets) .. " | " .. Spot(mpage.procSound) .. " | "
        .. Calls() .. " | " .. Kept() .. " | " .. Line(mns),
        "false false true | Sound on procs | Each ticked proc plays its style's sound as it lands, in a fight too. Pick each style's sound under"
        .. " Edit above. | TOPLEFT 0 -116 | TOPLEFT 0 -138 | " .. " | none | Aura sounds: 0 on, 0 refused | wanted: procs 0 | game can true"
        .. " | waiting false | channel SFX",
        "off by default: its tick free under Early resets too, saying what it does, level with Master volume; nothing told the game")
    Equal(Spot(mpage.items) .. " | " .. Spot(mpage.procs) .. " | " .. Spot(mpage.volume) .. " | " .. S[mpage.options].height,
        "TOPLEFT 312 -94 | TOPLEFT 312 -116 | TOPLEFT 312 -138 | 156", "the right-hand column and the options' height as they were")

    -- Ticked: Missile Barrage's two buffs, each with Long's Bell as its file; Clearcasting's Quick plays None: nothing.
    mpage.procSound:Click()
    local barrage = RowFor(mpage, "proc:400589")
    Equal(tostring(mns.Get("pulseProcSound")) .. " | " .. Calls() .. " | " .. Kept() .. " | " .. Line(mns) .. " | " .. Note(barrage.style.buttons[1]),
        "true | add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1 | 1,2 | Aura sounds: 2 on, 0 refused | wanted: procs 2"
        .. " | game can true | waiting false | channel SFX | Missile Barrage pulses Long. Click for Quick. Each style has its own size, time"
        .. " and sound, set under Edit above.",
        "ticked: each of Missile Barrage's buffs told the game on you, Bell's file, Sound Effects, a second apart at most; Clearcasting"
        .. " (None) not; the IDs saved; the row no longer says it needs the tick")
    Equal(tostring(ForeverEnhancedCooldownPulseDB.devSoundLog) .. " " .. tostring(mns.DevSoundLog), "nil nil", "no dev log in a release")

    -- Nothing changed: nothing told the game again.
    local mark = #H.auraSounds
    MP:Apply()
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(mns)
    FECPFrame:Refresh()
    Equal(Calls(mark), "", "applied again, a loading screen, a redraw: no calls with nothing new")

    -- Quick's sound picked: Clearcasting too. Every one of ours goes first, then all three are added.
    mark = #H.auraSounds
    mpage.sound.buttons[3]:Click()
    Equal(mns.Get("pulseSound") .. " | " .. Calls(mark) .. " | " .. Kept(), "chime | remove 1, remove 2, add player 12536 7466072 SFX 1,"
        .. " add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1 | 3,4,5",
        "Quick's sound Chime: each of ours removed, then Clearcasting with Chime's file and Missile Barrage again")

    -- Play at Master volume: told again on Master, and back.
    mark = #H.auraSounds
    mpage.volume:Click()
    local master = Calls(mark) .. " | " .. Line(mns):match("channel %a+")
    mark = #H.auraSounds
    mpage.volume:Click()
    Equal(master .. " || " .. Calls(mark), "remove 3, remove 4, remove 5, add player 12536 7466072 Master 1, add player 1326083 7466126 Master 1,"
        .. " add player 400589 7466126 Master 1 | channel Master || remove 6, remove 7, remove 8, add player 12536 7466072 SFX 1,"
        .. " add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1", "Master volume: every sound on Master, then back on Sound Effects")

    -- In a fight: nothing told the game. A change on the page waits with the
    -- procs, and one asked of the sounds themselves waits on its own; both
    -- told as the fight ends.
    H.Combat(true)
    mark = #H.auraSounds
    mpage.sound.buttons[1]:Click()
    local fight = Calls(mark) .. " | " .. tostring(mns.DebugReport():match("pending %a+"))
    H.Combat(false)
    Equal(fight .. " || " .. Calls(mark), " | pending true || remove 9, remove 10, remove 11, add player 1326083 7466126 SFX 1,"
        .. " add player 400589 7466126 SFX 1", "Quick's sound back to None in a fight: nothing told the game until it ends, then Clearcasting's gone")
    H.Combat(true)
    mark = #H.auraSounds
    MP:SetSounds("procs", { ["player:12536"] = "gold" })
    fight = Calls(mark) .. " | " .. Line(mns):match("waiting %a+")
    H.Combat(false)
    local ended = Calls(mark)
    mark = #H.auraSounds
    MP:Apply()
    Equal(fight .. " || " .. ended .. " || " .. Calls(mark) .. " | " .. Fought(), " | waiting true"
        .. " || remove 12, remove 13, add player 12536 7467072 SFX 1 || remove 14, add player 1326083 7466126 SFX 1, add player 400589 7466126"
        .. " SFX 1 | none", "sounds asked for in a fight wait for its end, then told; never a call in a fight")

    -- Missile Barrage unticked: its two go and nothing's left; ticked again: back.
    mark = #H.auraSounds
    RowFor(mpage, "proc:400589").check:Click()
    local gone = Calls(mark) .. " | " .. Kept() .. " | " .. Line(mns):match("%d+ on")
    mark = #H.auraSounds
    RowFor(mpage, "proc:400589").check:Click()
    Equal(gone .. " || " .. Calls(mark) .. " | " .. Kept(), "remove 15, remove 16 | none | 0 on || add player 1326083 7466126 SFX 1,"
        .. " add player 400589 7466126 SFX 1 | 17,18", "unticked: its sounds go, none kept; ticked again: back")

    -- Procs too unticked: none; ticked again: back.
    mark = #H.auraSounds
    mpage.procs:Click()
    local off = Calls(mark)
    mark = #H.auraSounds
    mpage.procs:Click()
    Equal(off .. " || " .. Calls(mark), "remove 17, remove 18 || add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1",
        "Procs too unticked: the sounds go with the pulses; ticked again: back")

    -- The game refusing them: counted, the first why in the debug line,
    -- nothing kept or printed, and not asked again until something changes.
    H.auraSoundRefuse = "blocked"
    mark = #H.auraSounds
    mpage.volume:Click()
    local refused = Calls(mark) .. " | " .. Kept() .. " | " .. #H.printed .. " | "
        .. (Line(mns):gsub("%(first error [^)]*blocked%)", "(first error ...blocked)"))
    mark = #H.auraSounds
    MP:Apply()
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(mns)
    local again = Calls(mark)
    H.auraSoundRefuse = nil
    mpage.volume:Click()
    Equal(refused .. " || " .. again .. " || " .. Calls(mark) .. " | " .. Line(mns), "remove 19, remove 20, refused player 1326083,"
        .. " refused player 400589 | none | 0 | Aura sounds: 0 on, 2 refused (first error ...blocked) | wanted: procs 2 | game can true"
        .. " | waiting false | channel Master ||  || add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1 | Aura sounds: 2 on,"
        .. " 0 refused | wanted: procs 2 | game can true | waiting false | channel SFX",
        "refused: counted with the first why, nothing kept, no error; not asked again for the same; the next change tries again")
    Equal(H.Problems(), "", "no errors from proc sounds")

    -- Forever Enhanced Cooldown Manager running the pulse: none here; turned
    -- off there, this one's told the game; on there again, they go.
    local manager = { on = true }
    local fns = Mage(Mine({ pulseProcSound = true }), { manager = manager })
    local there = Calls() .. " | " .. Line(fns):match("wanted: procs %d+")
    manager.on = false
    ForeverPulseLink:Notify(MANAGER)
    local here = Calls()
    mark = #H.auraSounds
    manager.on = true
    ForeverPulseLink:Notify(MANAGER)
    Equal(there .. " || " .. here .. " || " .. Calls(mark) .. " | " .. Kept(), " | wanted: procs 0 || add player 1326083 7466126 SFX 1,"
        .. " add player 400589 7466126 SFX 1 || remove 1, remove 2 | none",
        "with its pulse on there: no sounds here; off there: here's told the game; on there again: they go")

    -- A game without aura sounds, or without the containers: the tick greyed, saying why; nothing told, no errors.
    local results = {}
    for _, how in ipairs({ { api = false }, { bare = true } }) do
        local gns, gpage = Mage(Mine({ pulseProcSound = true, auraSoundIDs = { 7 } }), how)
        results[#results + 1] = tostring(gpage.procSound.checked) .. " " .. tostring(gpage.procSound.usable) .. " " .. Note(gpage.procSound)
            .. " " .. #H.auraSounds .. " " .. Kept() .. " " .. Line(gns):match("game can %a+") .. " " .. #H.printed
    end
    Equal(table.concat(results, " | "), "true false Your game can't play proc sounds. 0 none game can false 0 | true false Your game can't"
        .. " show proc pulses. 1 none game can true 0", "no aura sounds: greyed with why, nothing asked of the game; no containers:"
        .. " greyed with why, no procs so no sounds (last session's let go)")
    Equal(H.Problems(), "", "no errors without the game's aura sounds or containers")

    -- Loaded with last session's IDs: let go of as it loads, before anything
    -- is made; nothing made before you log in; a development build's log gone.
    local saved = Mine({ pulseProcSound = true, auraSoundIDs = { 41, 42 }, devSoundLog = { "last session" } })
    local lns = Mage(saved, { beforeLogin = true })
    H.Tick(lns)
    local before = Calls() .. " | " .. tostring(saved.auraSoundIDs) .. " | " .. tostring(saved.devSoundLog)
    Fire("PLAYER_LOGIN")
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(lns)
    Equal(before .. " || " .. Calls() .. " | " .. Kept(), "remove 41, remove 42 | nil | nil"
        .. " || remove 41, remove 42, add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1 | 1,2",
        "last session's let go as it loads, none made until you log in, then this session's, kept; the old dev log gone")
    -- Logging out or reloading: every one of them let go, so none outlives
    -- the session if the addon isn't loaded next time; the saved IDs kept.
    mark = #H.auraSounds
    Fire("PLAYER_LOGOUT")
    Equal(Calls(mark) .. " | " .. Kept() .. " | " .. tostring(saved.devSoundLog),
        "remove 1, remove 2 | 1,2 | nil", "logging out or reloading: every one let go, the saved IDs kept for the next load, nothing logged")

    -- Reloaded in a fight: nothing told the game until it ends.
    lns = Mage(Mine({ pulseProcSound = true }), { beforeLogin = true })
    H.lockdown = true
    H.Tick(lns)
    Fire("PLAYER_LOGIN")
    Fire("PLAYER_ENTERING_WORLD")
    H.Tick(lns)
    local waited = Calls() .. " | " .. Line(lns):match("waiting %a+")
    H.Combat(false)
    Equal(waited .. " || " .. Calls() .. " | " .. Line(lns):match("waiting %a+") .. " | " .. Fought(), " | waiting true"
        .. " || add player 1326083 7466126 SFX 1, add player 400589 7466126 SFX 1 | waiting false | none",
        "reloaded in a fight: the sounds wait for it to end, then they're told")
    H.character.class, H.character.classFile = "Druid", "DRUID"
    Equal(H.Problems(), "", "no errors from proc sounds")
end

-- Your pet's abilities (P:PetSpells, ns.PET_PULSE) ------------------------------------------------
-- The same as Forever Enhanced Cooldown Manager's: a warlock with his
-- felhunter out sees its Spell Lock and Devour Magic under Pet; ticked,
-- Spell Lock is watched by the rank the felhunter knows. The imp out
-- instead (UNIT_PET): Spell Lock stays listed to untick, saying the pet's
-- not out, and isn't watched; the imp's Phase Shift shows. A hunter's pet's
-- Dash is "pet:Dash"; a druid with the same spell known sees no Pet heading.

do
    local petKnows = {}
    local function Logged(class)
        H.Environment()
        _G.Enum.SpellBookSpellBank.Pet = 1
        _G.C_SpellBook.IsSpellKnown = function(id, bank) return bank == 1 and petKnows[id] == true end
        H.character.class, H.character.classFile = class, class:upper()
        local pns = H.Load(nil)
        H.Tick(pns)
        H.clock = H.clock + 5
        pns.ShowWindow()
        return pns, FECPFrame.pages.pulse
    end
    local function Pets(page)
        local rows = Rows(page)
        return rows:match("PET | (.-) | [A-Z]+ |") or rows:match("PET | (.*)$") or "none"
    end

    petKnows = { [19244] = true, [19647] = true, [19505] = true, [19731] = true }
    local pns, ppage = Logged("Warlock")
    Equal(Pets(ppage), "[ ] Devour Magic 8s Quick | [ ] Spell Lock 30s Quick", "felhunter out: its abilities with a cooldown, under Pet")
    RowFor(ppage, "pet:Spell Lock").check:Click()
    H.Tick(pns)
    local _, watchers = pns.Pulse:Watchers()
    local watch = watchers["pet:Spell Lock"]
    Equal(tostring(pns.PulsePicks()["pet:Spell Lock"]) .. " " .. tostring(watch and watch.spellID), "true 19647",
        "ticked: watched by the felhunter's rank 2")

    petKnows = { [4511] = true }
    Fire("UNIT_PET", "player")
    H.Tick(pns)
    ppage:Refresh()
    _, watchers = pns.Pulse:Watchers()
    Equal(Pets(ppage) .. " | " .. tostring(watchers["pet:Spell Lock"]), "[ ] Phase Shift 10s Quick | [x] Spell Lock pet not out Quick | nil",
        "the imp out: Spell Lock stays to untick, not watched; Phase Shift shows")
    Equal(Note(RowFor(ppage, "pet:Spell Lock").check), "Spell Lock pulses only while a pet that knows it is out. Untick to leave it out.",
        "its hover says why")

    petKnows = { [23099] = true }
    local _, hpage = Logged("Hunter")
    Equal(Pets(hpage) .. " " .. tostring(RowFor(hpage, "pet:Dash") ~= nil), "[ ] Dash 30s Quick true", "a hunter's pet's Dash")
    local _, dpage = Logged("Druid")
    Equal(Pets(dpage), "none", "a druid: no Pet heading")
    Equal(H.Problems(), "", "no errors from pet abilities")
end

Equal(H.Problems(), "", "no errors")
Equal(table.concat(H.misused, ", "), "", "no secret misused anywhere")
io.write("Pulse checks passed: " .. H.checks .. " assertions.\n")
