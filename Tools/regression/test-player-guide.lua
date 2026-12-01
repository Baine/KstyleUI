-- test-player-guide.lua: the player agent guide's generated lists match the code, and its section 6 says truly what loading a hand-edited settings file does.
-- Intent: the captain's approved part C of the modular-layout plan, a player agent guide and settings reference that a
-- gate check keeps current, asked for by two players so their agents can lay KstyleUI out for them.
local Guide = dofile("Tools/guide/player_guide.lua")
local Suite = dofile("Tools/regression/suite_env.lua")

local stale = Guide.Stale()
assert(#stale == 0, "out of date: " .. table.concat(stale, ", ") .. "; run " .. Guide.RUN .. " and commit the result")

-- Section 6, read in Core/Store.lua (fill and strip) and Core/Layout/Layout.lua (Resolve and CHECK): a setting of the
-- wrong type goes back to its default, a number outside its slider's range is kept as written, a panel size outside
-- the panel's limits is clamped, a panel field that is not allowed is ignored for that field alone, and a key no code
-- reads is kept untouched.
local _, fresh = Suite.New(nil, 1920, 1080)
local sizeRow = assert(fresh.Options.Row("UnitFrames", "player.fonts.health.size"), "the guide's example key is a setting")
local outside = sizeRow.max + 40
local saved = {
	version = fresh.Store.DB_VERSION,
	profiles = { Default = {
		UnitFrames = { enabled = true, player = { fonts = { health = { size = outside }, name = { size = "huge" } } } },
		Chat = { enabled = true, notASetting = 3, emptyTable = {} },
		QoL = { enabled = true },
		ActionBars = { enabled = true },
	} },
	layouts = { Default = {
		["chat.main"] = { shown = "sometimes", strata = "TOP", alphaIdle = 0.5, width = 5000, height = 9000, scale = 5,
			link = { snap = "none", bogus = true } },
		["qol.lootfeed"] = { width = 500 },
		["actionbars.bar1"] = { link = { snap = "all" } },
		["actionbars.bar2"] = { link = { snap = "actionbars.bar2" } },
	} },
}
local env, K = Suite.New(saved, 1920, 1080)
assert(#env._errors == 0 and K.ErrorCount() == 0, "a hand-edited file loads without an error: " .. tostring(env._errors[1]))

assert(K.Options.Read("UnitFrames", "player.fonts.name.size") == K.Options.Default("UnitFrames", "player.fonts.name.size"),
	"text where a number belongs goes back to the default")
assert(K.Options.Read("UnitFrames", "player.fonts.health.size") == outside,
	"a number outside its range is kept as written, so the guide tells agents to stay inside the ranges")
assert(K.Store.Module("Chat").notASetting == 3,
	"a key no code reads is kept in the file, so the guide does not call it ignored")

local chat = assert(K.Layout.Get("chat.main"), "the chat panel is registered")
assert(chat.shown == "always", "an unknown Shown rule is ignored and the default rule used, got " .. tostring(chat.shown))
assert(type(chat.strata) == "string" and chat.strata ~= "TOP", "an unknown strata is ignored and the default used")
assert(chat.alphaIdle == 0.5, "an allowed field beside an ignored one still applies")
assert(chat.width == 1000, "a panel size past its limits is clamped to them, got " .. tostring(chat.width))
assert(chat.height < 200, "a panel size over 8192 is ignored and the default used, got " .. tostring(chat.height))
assert(chat.scale == 1, "a scale outside 0.5 to 2 is ignored, got " .. tostring(chat.scale))
assert(chat.link == nil, "a link with an unknown field is rejected as a whole")

local loot = assert(K.Layout.Get("qol.lootfeed"), "the loot feed panel is registered")
assert(loot.width ~= 500, "a panel whose size is fixed ignores a saved size, got " .. tostring(loot.width))

local bar1 = assert(K.Layout.Get("actionbars.bar1"), "action bar 1 is registered")
assert(bar1.link and bar1.link.snap == "all", "a valid link is kept")
local bar2 = assert(K.Layout.Get("actionbars.bar2"), "action bar 2 is registered")
assert(bar2.link == nil, "a link that names its own panel is rejected as a whole")

env.FireEvent("PLAYER_LOGOUT")
local savedChat = assert(env.KstyleUIDB.profiles.Default.Chat, "chat is saved")
assert(savedChat.notASetting == 3, "a key no code reads survives the save")
assert(savedChat.emptyTable == nil, "an unknown empty table is dropped at the save")

print("test-player-guide: ok")
