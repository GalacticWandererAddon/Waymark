local _, ns = ...

-- Forever's new quests, by hand from Wowhead's Forever pages (2026-11-04): Data\WorldQuests.lua is
-- generated from a Classic database that has none of them. Rows as in that file's header. WorldQuests.lua
-- adds these on Forever only, and never over a row the generated data has.
-- Left empty, nobody has the fact yet: the steps after the first of Unending Torment and the letter (XP),
-- reputation rewards (no field for them). Captain Truman stands inside the Ruins, which have no map yet,
-- so his place is in his quest's text; the Unfinished Abomination has no spot either.
-- A Human's second letter step may be its own quest (95161 lists no Humans).
-- Thanes and the Excavation: Wowhead's guides, its quest pages blocked partway, so some wording is ours. Levels and
-- rewards with ids: Soaptastesok's community sheet (WoW Forever Leveling Tools). Larcenist's Belt is left off 96987:
-- the sheet gives it the Solid Gold Band's id. Quest-item objectives and Starving Arcane's kills are text only.
ns.ForeverQuestData = {
-- Classic quests Forever doesn't offer at all (the user's quest notes): never shown as on offer. By id, or
-- by name for a quest with a copy at each capital.
-- "Your Reward has Arrived!" (60860 and its kin, innkeepers): a reward letter's quest, not on offer (2026-11-08).
gone={},
goneNames={ ["Your Reward has Arrived!"]=true },
-- items that start a quest, found inside a dungeon: item = the instance (Learn.lua QuestItemDungeon): "find on map"
-- lights the dungeon's entrance, quest details say where. The Treaty of Understanding: the vault, Hall of Thanes.
-- The Ruins of Lordaeron's crests, letter, head and insignia, the Excavation Site's two Titan Relics: AllTheThings files
-- each quest's starting item under its dungeon, and our rows have them drop from its monsters or bosses (6 Dec).
itemIn={ [281030]=3065, [268579]=2999, [275521]=2999, [251522]=2999, [280438]=2999, [268535]=2999,
    [270865]=2998, [270866]=2998 },
-- Forever's own dungeons' entrances (the game's files have none): instance = { uiMapID, x, y }, 0-1. Learn.lua
-- LearnedEntrance takes a walked-in one first. The Hall of Thanes: Ironforge 32.5, 44.5 (the user, 2026-11-09).
entrances={ [3065]={ 1455, 0.325, 0.445 }, [2999]={ 1458, 0.725, 0.115 }, [2998]={ 1437, 0.48, 0.565 },
    [2959]={ 1416, 0.08, 0.62 },
    [2970]={ 1434, 0.214, 0.279 }, [3039]={ 2548, 0.375, 0.375 }, [2994]={ 1445, 0.75, 0.15 },
    [2974]={ 1447, 0.387, 0.334 }, [3001]={ 1449, 0.481, 0.061 } },
-- the same doors on another map, { uiMapID, x, y } each (Dungeon.lua EntrancesOn; a continent takes the first that
-- lands on it). The Ruins of Lordaeron's on Tirisfal Glades: 62.8, 67.6, the user's cursor on the door, 6 Dec.
entranceAlso={ [2999]={ { 1420, 0.628, 0.676 } } },
    -- (Ruins of Lordaeron: Undercity 72.5, 11.5; Excavation Site: Wetlands 48.0, 56.5; City of Dalaran: Alterac
    -- Mountains 8.0, 62.0. From warcrafttavern.com's dungeon guides, 2026-11-14, plain facts: the Drowned City
    -- underwater off Stranglethorn 21.4, 27.9 (a cavern by a large tablet, past the Vile Reef); Krol'dok
    -- Stronghold a cave west of the fortress gates, Riverglades 37.5, 37.5; Alcaz Prison in the big building's
    -- basement on Alcaz Island, Dustwallow 75, 15; Blackmaw Hold the furbolg tunnel in Azshara 38.7, 33.4 (the
    -- portal itself deeper, on Winterspring's map 66.6, 84.4); the Shaper's Terrace on the hill over Marshal's
    -- Refuge, Un'Goro 48.1, 6.1. Manor Mistmantle and the Barrow Deeps: no entrance published yet.)
-- Classic quests Forever gives otherwise: these fields of the row replaced (WorldQuests.lua), by its field
-- number in the row (9 preQuestSingle, 16 starts { npcs, objects, items }). From the user's quest notes and
-- what Learn.lua saw: who offered it, after what.
-- Teldrassil (940): Forever's chain is The Enchanted Glade, Darkness in the Glade (98392), The Oracle Tree
-- (98398), then the Oracle Tree Bark (object 673378) offers it, not Sentinel Arynia (2026-11-08).
fix={
[940]={ [9]={98398}, [16]={nil,{673378}} },
-- Alba Fairmoon's chain in Westfall ("Toxic Soil"): the sweep gave its steps no order, so all six stood on her pin
-- at once (the user, 6 Dec: "Pins show 6 quests available from Alba Fairmoon. Only 1 new actually is"). The order:
-- Wowhead's Forever series box, the same on all ten pages, and the story text (each step speaks of the one before),
-- 6 Dec. Murloc Gills is left free: the user took it a second after Testing the Wells (their Questie journal).
-- The State of the Mines comes after Testing the Wells, not Murloc Gills: its own words open "The well samples you
-- collected contain toxic metals!", and the series box's order is no order of needs (its second step, Murloc Gills,
-- was held while Testing the Wells waited to be handed in). The chain is a line, so Murloc Gills stands beside it,
-- free. The user, 7 Dec, of Testing the Wells' page: "no chain connection in the log."
-- Her first two are handed in to her (the user's shot, 6 Dec: "Testing the wells turnin not showing"; her window
-- offers Testing the Wells to hand in and lists Murloc Gills, held): their lines name nobody, so no bake read it.
[92742]={ [17]={{253092}} },  -- Testing the Wells
[92744]={ [17]={{253092}} },  -- Murloc Gills
[92745]={ [9]={92742} },  -- The State of the Mines, after Testing the Wells
[92747]={ [9]={92745} },  -- Moonbrook Espionage
[92748]={ [9]={92747} },  -- Explosive Consultation (to Stormwind)
[92749]={ [9]={92748} },  -- A Dynamite Plan
[92750]={ [9]={92749} },  -- Detonation at a Distance
[92751]={ [9]={92750} },  -- Detonation at a Distance (the kit)
[92752]={ [9]={92751} },  -- Explosive Consultation (back to Alba)
[92753]={ [9]={92752} },  -- Destruction in Deadmines
[92819]={ [9]={92753} },  -- Destruction in Deadmines (the detonator)
-- Forever's nine dungeons' swept quests (no givers in the sweep): who gives and takes them in, from Wowhead's
-- Forever pages, read one at a time on 6 Dec; [4] the side (77 Alliance, 178 Horde, none: both). Those Wowhead
-- names no giver for start inside the dungeon. Their places: the npcs below, or the generated data's rows.
-- Drowned City
[95775]={ [4]=178, [16]={{2519}}, [17]={{2519}} },  -- The Drowned City
[95776]={ [4]=178, [16]={{2464}}, [17]={{2464}} },  -- The Only Good Brinescale...
[95787]={ [4]=77, [16]={{2277}}, [17]={{2277}} },  -- Take Two With Water
[95788]={ [4]=77, [16]={{2277}}, [17]={{2277}} },  -- Magics of the Drowned City
[95789]={ [16]={{773}}, [17]={{773}} },  -- Shady Saltseers
[95791]={ [16]={{773}}, [17]={{773}} },  -- The Saltseer Captain
[96774]={ [4]=178, [16]={{264074}}, [17]={{264074}} },  -- Ancient Gurubashi Idol
[97130]={ [4]=77, [16]={{31439}}, [17]={{31439}} },  -- Ancient Gurubashi Secrets
-- Krol'dok Stronghold
[94968]={ [4]=178, [16]={{256418}}, [17]={{256418}} },  -- Eye of Mugg
[94969]={ [4]=77 },  -- Krol'dok No More!: starts inside, Wowhead names no giver
[94972]={ [4]=178, [16]={{256710}}, [17]={{256710}} },  -- Tome of Twilight
[94975]={ [4]=178, [16]={{258570}}, [17]={{258570}} },  -- A Token of Vengeance
[94982]={ [4]=77, [16]={{257558}}, [17]={{257558}} },  -- Eye of Mugg
[94983]={ [4]=77, [16]={{258023}}, [17]={{258023}} },  -- Twilight Mementos
[94984]={ [4]=77, [16]={{257591}}, [17]={{257591}} },  -- Tome of Twilight
[95056]={ [4]=178 },  -- Krol'dok No More!: starts inside, Wowhead names no giver
[96771]={ [4]=77, [16]={{268425}}, [17]={{268425}} },  -- Vengeance of the Highborne
-- Alcaz Prison
[95262]={ [4]=77, [16]={{260271}} },  -- The Secret Prison
[95263]={ [4]=77, [17]={{260271}} },  -- Somber News: Wowhead names no giver
[96337]={ [17]={nil,{611086}} },  -- More Valuable Than Gold: ends at Connery's Trunk (AllTheThings' note, 6 Dec)
[95309]={ [4]=178, [16]={{260383}} },  -- No Orc Left Behind
[95454]={ [4]=178 },  -- The Honor of the Kor'kron: starts inside, Wowhead names no giver
[95483]={ [4]=178, [17]={{4949}} },  -- Thrall Needs to Know: Wowhead names no giver
[96332]={ [4]=178, [16]={{260383}}, [17]={{260383}} },  -- A Little Payback
[96334]={ [4]=178, [16]={{260383}}, [17]={{3144}} },  -- Blood Red Bandanas
-- [96335] The Man in the Iron Chains: starts inside, Wowhead names no giver
-- [96337] More Valuable Than Gold: starts from Mason Connery's note, found inside; ends at Connery's Trunk, Westfall 43.4, 67.9 (an object: no row for it here)
[96369]={ [4]=178 },  -- Bad News for Folkar: starts inside, Wowhead names no giver
[96381]={ [4]=77, [16]={{260271}}, [17]={{260271}} },  -- A Bit of Wet Work
[96772]={ [4]=77, [16]={{20735}}, [17]={{20735}} },  -- The Dragon's Journal
-- Blackmaw Hold
[92065]={ [16]={{236573}}, [17]={{236573}} },  -- Blackmaw Reclamation
[92066]={ [16]={{249853}}, [17]={{249853}} },  -- The Twin Bears
-- [92067] Feeding Time!: starts inside, Wowhead names no giver
[92069]={ [16]={{8405}}, [17]={{8405}} },  -- Claws That Rend, Tusks that Gore
[92070]={ [17]={{249855}} },  -- A Lost Memento: starts from the Feathered Charm Necklace, found inside
[92343]={ [4]=178, [16]={{5770}}, [17]={{5770}} },  -- Get to the Roots of It
[92344]={ [4]=77, [16]={{4217}}, [17]={{4217}} },  -- Get to the Roots of It
[96246]={ [16]={{235903}}, [17]={{235903}} },  -- Blackmaw Pouches
[97173]={ [4]=77, [16]={{31439}}, [17]={{31439}} },  -- Blackmaw Magic
[97198]={ [4]=178, [16]={{259118}}, [17]={{259118}} },  -- Blackmaw Magic
[97327]={ [16]={{235903}}, [17]={{235903}} },  -- Blackmaw Pouches
-- the Shaper's Terrace
[95790]={ [4]=77, [17]={{8256}} },  -- Digestible Research: Wowhead names no giver
-- the Excavation Site's, by AllTheThings (6 Dec): Seeking Caitlin leads to Lost in the Thicket Things (its breadcrumb,
-- shut once that one is taken; Caitlin gives it); Fallen in the Fen is given by Dorin's brother, found inside
[95737]={ [27]=95647 },  -- Seeking Caitlin
[95795]={ [4]=77, [16]={{262465}} },  -- Fallen in the Fen (the Alliance's: AllTheThings; Dorin and his brother are)
[95924]={ [4]=77, [16]={{8256}}, [17]={{8256}} },  -- Panic at the Digsite
[95925]={ [4]=77, [16]={{8256}}, [17]={{8256}} },  -- Mapping the Way Forward
[95926]={ [4]=178, [16]={{2055}}, [17]={{2055}} },  -- The Dark Crystal
[95928]={ [4]=178, [16]={{263445}}, [17]={{263445}} },  -- Crystalline Elements
[97049]={ [4]=178, [16]={{10136}}, [17]={{10136}} },  -- Essence of Seeping Slimes
},
quests={
-- Teldrassil (the user's quest note, 2026-11-08: Byancie doesn't offer it yet with The Great Tree Provides in the log;
-- the sweep had nothing before it. Byancie makes the salve from what that quest brings her: after it)
[99073]={"Easing Suffering",10,4,nil,nil,141,nil,nil,{99050},nil,nil,nil,nil,nil,nil,{{6094}},{},nil,"Take the Lashwater Salve to Sentinel Eralya Leafshadow on the road to the Oracle Tree.",85,nil,nil,nil,nil},
-- Ruins of Lordaeron: the Horde's
[92401]={"A Frightened Request",22,15,178,0,130,0,0,nil,nil,nil,nil,nil,nil,nil,{{250686}},{{250686}},nil,"Investigate the disappearance of Edward Heartweaver in the Ruins of Lordaeron.",4600,nil,81,nil,{{{251485,1},{251486,1}}}},
[92421]={"Light's Justice",22,15,178,0,1497,0,0,nil,nil,nil,nil,nil,nil,nil,{{266484}},{{266484}},{nil,nil,{{268580}}},"Collect 25 Intact Limbs within The Ruins of Lordaeron for Morbin Lightbane in the Undercity.",4600,nil,81,nil,{{{279874,1},{279875,1}},nil,4500}},
[95216]={"The New Plague",22,16,178,0,1497,0,0,nil,nil,nil,nil,nil,nil,nil,{{11835}},{{11835}},{nil,nil,{{275443}}},"Collect the Highly Toxic Strain from Witherfang in Ruins of Lordaeron for Theodore Griffs in Undercity.",5450,nil,81,nil,{{{279876,1},{279877,1}}}},
[92422]={"The Wrath of Rath'mael",22,15,178,0,85,0,0,nil,nil,nil,nil,nil,nil,nil,{{251001}},{{251001}},{{{250657}}},"Kill Rath'mael in the Ruins of Lordaeron for Deathguard Kristof in Brill.",4600,nil,81,nil,{{{251533,1},{251534,1}}}},
[95204]={"Crest of Lordaeron",22,16,178,0,1497,0,0,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{275521}},{{7825}},nil,"Bring the Crest of Lordaeron to Oran Snakewrithe in Undercity.",5450,nil,81,275521,{{{280567,1}}}},
[97288]={"Unending Torment",21,16,178,0,1497,0,97289,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{280438}},{{2055}},nil,"Deliver the Abominable Head to Master Apothecary Faranell within the Undercity.",3450,nil,81,280438,nil},
[97289]={"Unending Torment",21,16,178,0,1497,0,97290,{97288},nil,nil,nil,nil,nil,nil,{{2055}},{{271613}},nil,"Bring the Head of the Baron to the body of Othmar in the Undercity.",nil,nil,81,268518,nil},
[97290]={"Unending Torment",21,16,178,0,1497,0,97291,{97289},nil,nil,nil,nil,nil,nil,{{271613}},{{2055}},nil,"Report your findings to Master Apothecary Faranell in Undercity.",nil,nil,81,nil,{{{279867,1},{279865,1},{279864,1}}}},
[97291]={"Unending Torment",21,16,178,0,1497,0,97292,{97290},nil,nil,nil,nil,nil,nil,{{2055}},{{2055}},{nil,nil,{{281246},{281300},{8923}}},"Collect a Toxic Skullcap from Tawny Grisette in the Trade Quarter, Blisterweed near the Herbalism Trainer, and Essence of Agony from the poison vendor in the Rogues' Quarter for Master Apothecary Faranell in Undercity.",nil,nil,81,nil,nil},
[97292]={"Unending Torment",21,16,178,0,1497,0,0,{97291},nil,nil,nil,nil,nil,nil,{{2055}},{{2055}},{{{272513,"Hissing Serum administered"}}},"Inject the Hissing Serum into the system above Othmar's body for Master Apothecary Faranell.",nil,nil,81,281327,nil},
-- Ruins of Lordaeron: the Alliance's
[95189]={"Crest of Lordaeron",22,16,77,0,1519,0,0,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{268579}},{{15991}},nil,"Return the Crest of Lordaeron to Lady Dena Kennedy in Stormwind City.",6200,nil,81,268579,{{{280567,1}}}},
[95195]={"Bloodied Insignia",22,16,77,0,1519,0,0,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{268535}},{{466}},{nil,nil,{{268540}}},"Collect 10 Bloodied Insignias and take them to General Marcus Jonathan in Stormwind City.",6200,nil,81,nil,{{{279868,1},{279869,1}},nil,4500}},
[95250]={"Abominable Creatures",21,16,77,0,0,0,0,nil,nil,nil,nil,nil,nil,nil,{{265701}},{{265701}},{nil,nil,{{268518}}},"Slay The Baron in the Ruins of Lordaeron and bring its head to Captain Truman, just inside the entrance, on the left.",3900,nil,81,nil,{{{279864,1},{279865,1},{279867,1}}}},
[92415]={"Remember That I Love You",22,15,77,0,1519,0,95161,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{251522}},{{14450}},nil,"Bring the Blood-Stained Letter to Orphan Matron Nightingale in Stormwind City.",6200,nil,81,251522,nil},
[95161]={"Remember That I Love You",22,15,76,0,10,0,0,{92415},nil,nil,nil,nil,nil,nil,{{14450}},{{228}},nil,"Deliver the Blood-Stained Letter to Avette Fellwood in Duskwood.",nil,nil,81,251522,{{{279870,1}}}},
-- The Hall of Thanes
[96403]={"Important Heirlooms",15,10,77,0,1537,0,0,nil,nil,nil,nil,nil,nil,nil,{{265003}},{{265003}},{nil,nil,{{274289}}},"Collect 8 Dwarven Heirlooms from the Hall of Thanes.",2950,nil,81,nil,{{{279898,1},{280096,1}}}},
[96394]={"The Restless Dead",15,10,76,0,1537,0,0,nil,nil,nil,nil,nil,nil,nil,{{264943}},{{264943}},{{{263389},{263390}}},"Put the Enraged Apparitions and Tormented Souls in the Hall of Thanes to rest for Afadra Dunwall.",2300,nil,81,nil,{{{279897,1},{280095,1}}}},
-- Earthseer Farsen's camp over Gol'Bolar Quarry (the swept rows had no givers: Farsen's Watch never showed, the user
-- 6 Dec). Givers, places and the kill from AllTheThings' Forever data; levels, words, XP and order from the server's.
-- Farsen's Watch needs no breadcrumb: the game offered it to a level 14 dwarf who had not done it (the quest record).
[96408]={"A Visitor to Dun Morogh",13,9,77,0,1,0,96392,nil,nil,nil,nil,nil,nil,nil,{{1376}},{{264936}},nil,"Investigate the campsite overlooking the Gol'Bolar Quarry.",675,nil,nil,nil,nil},
[96392]={"Farsen's Watch",13,9,77,0,1,0,96390,nil,nil,nil,nil,nil,nil,nil,{{264936}},{{264936}},nil,"Speak with Earthseer Farsen and ask him to lend you his far sight to observe the Dark Iron threat.",675,nil,nil,nil,nil},
[96390]={"Nip 'Em in the Bud",13,9,77,0,1,0,0,{96392},nil,nil,nil,nil,nil,nil,{{264936}},{{264936}},{{{6123}}},"Slay Dark Iron Spies in Dun Morogh.",900,nil,nil,nil,nil},
[96391]={"Underground Map",15,9,77,0,1,0,96393,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{274268}},{{264936}},nil,"Take the Dark Iron Map to Earthseer Farsen in Dun Morogh.",1050,nil,81,274268,nil},
[96393]={"Old Ironforge Incursion",16,9,76,0,1,0,0,{96391},nil,nil,nil,nil,nil,nil,{{264936}},{{2784}},nil,"Deal with the Dark Iron incursion in the Hall of Thanes, then report to King Magni Bronzebeard in Ironforge.",3200,nil,81,nil,{{{279894,1},{279895,1},{279896,1}}}},
[98423]={"The Treaty of Understanding",16,9,77,0,1537,0,0,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{281030}},{{2784}},nil,"Bring the treaty from the vault in the Reliquary of Kings to King Magni Bronzebeard in Ironforge.",2550,nil,81,281030,nil},
[96395]={"An Ancient Grudge",15,10,0,0,0,0,0,nil,nil,nil,nil,nil,nil,nil,{{265002}},{{265002}},{{{261306}}},"Put Faldrim Anvilmar to rest for the Ghostly Attendant in Anvilmar's Rest.",2300,nil,81,nil,{{{279899,1},{279900,1}}}},
-- City of Dalaran (the user's paste of Wowhead's pages; rewards wait on their item ids)
[96984]={"Heart of Disruption",33,24,178,0,0,0,97287,{92434},nil,nil,nil,nil,nil,nil,{{269127}},{{2410}},nil,"Collect the Arcane Mote in the City of Dalaran for Magus Wordeen Voidglare in Tarren Mill.",9400,nil,81,nil,{{{279842,1},{279843,1},{279844,1}}}},
[96986]={"The Grave Knight",33,24,178,0,267,0,0,nil,nil,nil,nil,nil,nil,nil,{{2278}},{{2278}},{{{247126}}},"Defeat Atrexis the Grave Knight in the City of Dalaran for Melisara in Tarren Mill.",9400,nil,81,nil,{{{251963,1},{251965,1}}}},
[96988]={"Source of Power",33,24,178,0,1497,0,0,nil,nil,nil,nil,nil,nil,nil,{{11044}},{{11044}},nil,"Collect 6 Cracked Sentry Cores in the City of Dalaran for Doctor Martin Felben in Undercity.",9400,nil,81,nil,{{{279847,1},{279848,1}}}},
[96987]={"Opportunistic Education",33,24,178,0,0,0,0,nil,nil,nil,nil,nil,nil,nil,{{268743}},{{268743}},nil,"Collect the Founding of Dalaran from the City of Dalaran for Rexxie Copperclutch near the sewer entrance.",9400,nil,81,nil,{{{279845,1}}}},
[92489]={"Power Overwhelming",33,24,77,0,1519,0,0,nil,nil,nil,nil,nil,nil,nil,{{5694}},{{5694}},{{{246016}}},"Slay the Mana Elemental in the City of Dalaran for High Sorcerer Andromath in Stormwind City.",9400,nil,81,nil,{{{251962,1},{279849,1}}}},
[92456]={"A Green Sample",33,24,77,0,1519,0,0,nil,nil,nil,nil,nil,nil,nil,{{5502}},{{5502}},nil,"Collect a Fel Infused Blossom from the City of Dalaran for Shylamiir in Stormwind City.",9400,nil,81,nil,{{{279835,1},{279836,1}}}},
[92458]={"Heart of Disruption",33,24,77,0,0,0,92459,{92432},nil,nil,nil,nil,nil,nil,{{269127}},{{269127}},nil,"Collect the Arcane Mote for the Image of Archmage Modera near the City of Dalaran. First An Alarming Request, from Emissary Jacques in Southshore's town hall.",9400,nil,81,nil,{{{279841,1},{279839,1},{279840,1}}}},
[92457]={"Starving Arcane",33,24,77,0,0,0,0,nil,nil,nil,nil,nil,nil,nil,{{269127}},{{269127}},nil,"Defeat 8 Seeking Remnants, 8 Saturated Remnants and 8 Mana Echoes inside the City of Dalaran for Archmage Modera. First An Alarming Request, from Emissary Jacques in Southshore's town hall.",9400,nil,81,nil,{{{279837,1},{279838,1}}}},
-- Excavation Site (no XP or turn-ins yet, but for the relic)
[95647]={"Lost in the Thicket Things",31,24,77,0,11,0,95809,nil,nil,nil,nil,nil,nil,nil,{{1480}},nil,nil,"Find Caitlin Grassman's husband in the Excavation Site.",nil,nil,81,nil,nil},
[95772]={"Songblade Search",31,24,77,0,44,0,0,nil,nil,nil,nil,nil,nil,nil,{{956}},nil,nil,"Find Dorin Songblade's brother at the Excavation Site.",nil,nil,81,nil,{{{271769,1},{271768,1}}}},
[95646]={"Horrors in the Highland",31,24,77,0,11,0,0,{463},nil,nil,nil,nil,nil,nil,{{1244}},nil,nil,"Deal with the horrors at the Excavation Site for Rethiel the Greenwarden.",nil,nil,81,nil,{{{271667,1},{271664,1},{271670,1}}}},
[95810]={"Lost Relic Carry",31,24,77,0,11,0,98824,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{270865}},{{1077}},nil,"Bring the Titan Relic, dropped by the Relic Guardian, to Prospector Whelgar in the Wetlands excavation site.",1250,nil,81,270865,nil},
[98824]={"Prehistoric Prism",31,24,77,0,11,0,0,{95810},nil,nil,nil,nil,nil,nil,{{1077}},nil,nil,"Follows Lost Relic Carry.",nil,nil,81,nil,{{{271766,1},{271767,1},{271716,1}}}},
[98815]={"Highland Hides",28,24,77,0,11,0,0,{469},nil,nil,nil,nil,nil,nil,{{2094}},nil,nil,"For James Halloran, after Daily Delivery.",nil,nil,81,nil,{{{2545,1},{3561,1},{3681,1}}}},
[95809]={"Heartwoven",31,24,77,0,11,0,0,{95647},nil,nil,nil,nil,nil,nil,{{262681}},nil,nil,"Follows Lost in the Thicket Things.",nil,nil,81,nil,{{{280766,1}}}},
-- (Past Due is Scarlet Monastery's, not the Excavation Site's: the server files it there, 796, AllTheThings' maps and its
-- own words say so, 6 Dec)
[96800]={"Past Due",30,30,77,0,796,0,0,nil,nil,nil,nil,nil,nil,nil,{{264265}},{{264265}},{nil,nil,{{273169}}},"Retrieve The Lost Magic of the Runemasters from Arcanist Doan in the Library of the Scarlet Monastery for Magus Olvek in Dalaran.",nil,nil,81,nil,nil},
[95697]={"Changing Tastes",31,24,178,0,1637,0,0,nil,nil,nil,nil,nil,nil,nil,{{3368}},nil,nil,"From the Excavation Site, for Borstan in Orgrimmar.",nil,nil,81,nil,{{{280766,1},{280805,1}}}},
[95682]={"Open the Maw",31,24,178,0,11,0,0,{95663},nil,nil,nil,nil,nil,nil,{{13155}},nil,nil,"For the Deathstalker Agent hiding in the hills by the Excavation Site.",nil,nil,81,nil,{{{271740,1},{271732,1}},{{271745,1}}}},
[95664]={"Elder Knowledge",31,24,178,0,0,0,98823,nil,nil,nil,nil,nil,nil,nil,{nil,nil,{270866}},nil,nil,"Loot the Titan Relic from the last boss of the Excavation Site.",nil,nil,81,nil,nil},
[98823]={"Earthen Echo",31,24,178,0,0,0,0,{95664},nil,nil,nil,nil,nil,nil,{{9087}},nil,nil,"Follows Elder Knowledge.",nil,nil,81,nil,{{{271766,1},{271767,1},{271719,1}}}},
},
npcs={
[250686]={"Tabitha Heartweaver",nil,"H","IE/vFRN"},
[266484]={"Morbin Lightbane",nil,"H","tFM7E9d"},
[251001]={"Deathguard Kristof",nil,"H","HFYLE5z"},
[11835]={"Theodore Griffs",nil,"H","tFOqE/J"},
[15991]={"Lady Dena Kennedy",nil,"A","oC2UFAs"},  -- Stormwind 69.0, 29.0 (QuestieDB 68.0, 28.9; a second spot at 64, 6, the map's top edge, dropped 6 Dec)
[265701]={"Captain Truman",nil,"A"},
[271613]={"Unfinished Abomination",nil,"H"},
[250657]={"Rath'mael"},
[272513]={"Hissing Serum Administered"},
[250660]={"The Baron"},
[250483]={"Witherfang"},
[250689]={"Living Monstrosity"},
[250623]={"Mangled Cadaver"},
[250626]={"Skeletal Soldier"},
[250622]={"Ragged Ghoul"},
[250624]={"Skeletal Mage"},
[255109]={"Flesh Golem"},
[250656]={"Fallen Berserker"},
[255964]={"Fallen Necromancer"},
[250627]={"Ghoul"},
[250630]={"Plague Ghoul"},
[250618]={"Skeleton"},
[265003]={"Thom Filch",nil,"A"},
[264943]={"Afadra Dunwall",nil,"A"},
[264936]={"Earthseer Farsen",nil,"A","NDd9Eiz"},  -- (Dun Morogh 64.8, 58.4: AllTheThings' Forever data, 6 Dec)
[265002]={"Ghostly Attendant",nil,"AH"},
[261306]={"Faldrim Anvilmar"},
[263389]={"Enraged Apparition"},
[263390]={"Tormented Soul"},
[269127]={"Image of Archmage Modera",nil,"AH"},
[268743]={"Rexxie Copperclutch",nil,"AH"},
[247126]={"Atrexis the Grave Knight"},
[1480]={"Caitlin Grassman",nil,"A"},
[262465]={"Daewyn Songblade",nil,"A"},  -- (inside the Excavation Site: no spot)
[262681]={"Ardin Grassman",nil,"A"},  -- (inside the Excavation Site: no spot)
[246016]={"Arcanic Enigma"},
[260326]={"Relic Guardian"},
[264265]={"Magus Olvek",nil,"AH"},
-- the dungeon quests' givers Classic never had (Wowhead's Forever pages, 6 Dec). No spot: Wowhead gives none for
-- them (AllTheThings' spots join from Data/ForeverGivers.lua). The Riverglades' six get theirs at the end of
-- this file (the zone is Forever's own).
[20735]={"Archmage Lan'dalock",nil,"A"},  -- no spot on Wowhead
[31439]={"Archmage Timear",nil,"A"},  -- no spot on Wowhead
[235903]={"Ekkal",nil,"AH","iF3eDkB"},  -- 16 42, 38.8
[236573]={"Gatekeeper Rageroar",nil,"AH","iGBTDj3"},  -- 16 42.2, 20.2
[249853]={"Lorekeeper Nok",nil,"AH","iGBZDkg"},  -- 16 41.4, 20
[249855]={"Unele",nil,"AH","iGCWDjO"},  -- 16 43, 18.2
[256418]={"Krom'rosh",nil,"H"},  -- Riverglades 59.4, 45.6
[256710]={"Tran'gul",nil,"H"},  -- Riverglades 59.4, 44
[257558]={"Demar Brant",nil,"A"},  -- Riverglades 66.6, 81
[257591]={"Ashe Amberhall",nil,"A"},  -- Riverglades 66.6, 81
[258023]={"Sergeant Riftan",nil,"A"},  -- Riverglades 30.6, 49
[258570]={"Da'grosh",nil,"H"},  -- Riverglades 33.4, 38
[259118]={"Muln Earthfury",nil,"H","BEuUE/I"},  -- 215 33.4, 22.4
[260271]={"Sully McCleary",nil,"A","gEBjD1Q"},  -- 15 63.4, 42.4
[260383]={"Sergeant Ulka",nil,"H","gEOWDvs"},  -- 15 70.2, 19
[263445]={"Mayena Earthseeker",nil,"H","BEukE9y"},  -- 215 34.8, 22
[264074]={"Mazu'kon",nil,"H","BEveFAF"},  -- 215 32.4, 20.6
[268425]={"Ranath Nightstride",nil,"A"},  -- no spot on Wowhead
},
-- things a quest ends at (WorldQuests.lua joins them since 6 Dec)
objects={
[611086]={"Connery's Trunk","XCM4FP6"},  -- 1436 43.4, 67.9 (AllTheThings' note)
},
items={
[268535]={"Bloodied Insignia",{250689,250623,250626,250622,250624,250656,255109,255964,250627,250630,250618},nil,{11.7,5,4.2,2.7,2.3,2.3,2,1.7,1.5,1.4,0.8}},
[268580]={"Intact Limbs",{255964,250618,250656,250623,250624,250626,255109,250630,250689,250627,250622},nil,{29,25,25,23,22,19,19,18,16,15,13}},
[275443]={"Highly Toxic Strain",{250483},nil,{42}},
[275521]={"Crest of Lordaeron"},
[268579]={"Crest of Lordaeron"},
[280438]={"Abominable Head",{250660},nil,{41}},
[268518]={"Head of the Baron",{250660}},
[268540]={"Bloodied Insignia",{250656,250623,255109,255964,250626,250624,250689,250618,250627,250622,250630},nil,{25.3,21.8,10.8,9,7,5.4,4.7,3.8,3.1,2.5,0.4}},
[251522]={"Blood-Stained Letter",{250657}},
[281246]={"Toxic Skullcap"},
[281300]={"Blisterweed"},
[8923]={"Essence of Agony"},
[281327]={"Hissing Serum"},
[251485]={"Edward's Knife"},
[251486]={"Tabitha's Cuffs"},
[279874]={"The Stitcher"},
[279875]={"Spare Part Bindings"},
[279876]={"Plaguefang"},
[279877]={"Blight Gloves"},
[251533]={"Forsaken Greataxe"},
[251534]={"Gnarled Necromancer's Staff"},
[280567]={"Small Sack of Gems"},
[279867]={"Slain Baron's Signet"},
[279865]={"Grave Shroud"},
[279864]={"Monstrous Cleaver"},
[279868]={"Duty Bound Leggings"},
[279869]={"Remembrance Armor"},
[279870]={"Tarnished Locket"},
[274289]={"Dwarven Heirloom"},
[274268]={"Dark Iron Map",{6123}},  -- (the Dark Iron Spies east of Gol'Bolar; Captain Beld too, not in our data. ATT, 6 Dec)
[281030]={"The Treaty of Understanding"},
[279898]={"Dwarven Tome"},
[280096]={"Tomb Robber's Gloves"},
[279894]={"Calibrated Blunderbuss"},
[279895]={"Ironforge Greathammer"},
[279896]={"Deepblaze"},
[279897]={"Dusty Belt"},
[280095]={"Cryptwalker Bracers"},
[279899]={"Catacomb Cloak"},
[279900]={"Deepgrave Trousers"},
[279837]={"Fallen Guard's Pendant"},
[279838]={"Arcane Infused Rod"},
[279835]={"Vine Pruner's Cloak"},
[279836]={"Thorn Protecting Girdle"},
[279841]={"Defender of Dalaran"},
[279839]={"Spellguard Pauldrons"},
[279840]={"Renewing Footpads"},
[251962]={"Violet Sash"},
[279849]={"Runebound Gloves"},
[279842]={"Battle Spaulders"},
[279843]={"Enchanted Sandals"},
[279844]={"Striking Staff"},
[279845]={"Solid Gold Band"},
[279847]={"Unstable Power Core"},
[279848]={"Construct Cloak"},
[251963]={"Gravewalker Boots"},
[251965]={"Undead Knight's Bracers"},
[2545]={"Malleable Chain Leggings"},
[3561]={"Resilient Poncho"},
[3681]={"Recipe: Crocolisk Gumbo"},
[280766]={"Satchel of Potions"},
[271667]={"Ironwood Destroyer"},
[271664]={"Hornbeam Heft"},
[271670]={"Curl of Life"},
[271769]={"Daewyn's Girdle"},
[271768]={"Songblade Stabilizer"},
[271766]={"Heavehammer"},
[271767]={"Healer's Staff"},
[271716]={"Explorer's Dustcover"},
[271740]={"Knife-Polishing Rag"},
[271732]={"Dirt-Heavy Bracers"},
[271745]={"Bloody Map"},
[280805]={"Serrated Raptor Claw"},
[271719]={"Furs of the Earthen Ring"},
[270866]={"Titan Relic"},
[273036]={"Graveweave Bindings"},
[273032]={"Bonebinder's Signet"},
[273033]={"Gravespike Repeater"},
[273031]={"Runemender's Seal"},
[273034]={"Ephemeral Grips"},
[273035]={"Mana-Warped Chain Shirt"},
[273045]={"Drape of Shifting Energy"},
[273043]={"Wand of Mana Concentration"},
[273044]={"Violet Sorcerer's Robes"},
[273046]={"Guardian's Dualblade"},
[273047]={"Unstable Crystalline Shoulderpads"},
[273048]={"Refractory Scaleguards"},
[273099]={"Blueprint: Spinning Wheel"},
[273041]={"Slitherwrap Girdle"},
[273042]={"Manascale Treads"},
[273040]={"Spine of the Devourer"},
[273038]={"Garb of Fallen Felbark"},
[273039]={"Blightleaf Rope"},
[273037]={"Felbough Arm"},
[273054]={"Cartilage Shapers"},
[273055]={"Bonepile Gaze"},
[273053]={"Tendonscraper Dagger"},
[251961]={"Arcane Mote"},
[273051]={"Violet Sorcerer's Mantle"},
[273052]={"Ponderous Orb"},
[273049]={"Archmagister's Faceted Pendant"},
[273103]={"Blueprint: Arcane Salvager"},
[271203]={"Segmented Spider Leg"},
[271202]={"Witherbite Bracers"},
[271201]={"Atrophic Girdle"},
[271206]={"Leftover Abomination Skin"},
[271204]={"Meathook Slicer"},
[271205]={"Abomination Bones"},
[271211]={"Vilewalkers"},
[271212]={"Bloodied Chestwraps"},
[271218]={"Vileblood Scimitar"},
[271207]={"Rotmender's Leggings"},
[271216]={"Scepter of the Abandoned"},
[271208]={"Grip of Fear"},
[271210]={"Tuskwrap Belt"},
[271217]={"Corpse Chopper"},
[271209]={"Bonerust Leggings"},
[271213]={"Mirror of Rath'mael"},
[271215]={"Coldspire Staff"},
[271214]={"Rotmender's Treads"},
[273085]={"Blueprint: Fermenter"},
[271097]={"Spiritwraith Drape"},
[270227]={"Ephemeral Choker"},
[271096]={"Aetherwisp Bracers"},
[270230]={"Kindlegem Girdle"},
[271095]={"Fang of Magmatus"},
[270231]={"Flamefist Grips"},
[270229]={"Treads of the Protector Golem"},
[270228]={"Golemheart Stave"},
[271098]={"Golemguard Chest"},
[274286]={"Durgen Dirgehammer's Head"},
[270256]={"Durgen's Crescent Axe"},
[270260]={"Direhammer Leggings"},
[270261]={"Robes of the Disgraced Thane"},
[273022]={"Supple Bellyskin Leggings"},
[273023]={"Saltscale Girdle"},
[273024]={"Glinteye Slippers"},
[273027]={"Raptor's Gaze"},
[273026]={"Garb of Florid Feathers"},
[273025]={"Raptorclaw Greaves"},
[273106]={"Blueprint: Greenhouse"},
[270865]={"Titan Relic"},
[273028]={"Reliquary Mantle"},
[273029]={"Golemsight Long Gun"},
[273030]={"Ring of Power Regulation"},
[273097]={"Blueprint: Rock Garden"},
[273169]={"The Lost Magic of the Runemasters"},
[273109]={"Blueprint: Trapper's Workbench"},
[274293]={"Spellsever Crossbow"},
[252847]={"Pattern: Mender's Leather Shoes"},
[252899]={"Pattern: Mender's Mail Boots"},
[252846]={"Pattern: Skycaller's Leather Shoes"},
[252845]={"Pattern: Warden's Leather Shoes"},
[251341]={"Plans: Guard's Chain Shirt"},
[251360]={"Plans: Veteran's Gloves"},
[251361]={"Plans: Guard's Gloves"},
[251362]={"Plans: Protector's Gloves"},
[251363]={"Plans: Acolyte's Gloves"},
[251364]={"Plans: Crusader's Gloves"},
[252777]={"Pattern: Brawler's Leather Gloves"},
[252778]={"Pattern: Trapper's Leather Gloves"},
[252779]={"Pattern: Defender's Leather Gloves"},
[252780]={"Pattern: Totemic Leather Gloves"},
[252781]={"Pattern: Stormrider's Leather Gloves"},
[252782]={"Pattern: Wisdom's Leather Gloves"},
[253902]={"Pattern: Filigreed Pristine Gown"},
[253904]={"Pattern: Filigreed Silky Gown"},
[253906]={"Pattern: Filigreed Flame Gown"},
[253908]={"Pattern: Filigreed Shadow Gown"},
[253910]={"Pattern: Filigreed Pearly Gown"},
[253912]={"Pattern: Filigreed Shining Gown"},
[272996]={"Trogg Scepter"},
[272998]={"Bone Knuckles"},
[272999]={"Barbaric Crossbow"},
[273003]={"Searing Dagger"},
[273005]={"Satyrskin Cloak"},
[273007]={"Chasm Walkers"},
[251375]={"Plans: Veteran's Silvered Chain Leggings"},
[251376]={"Plans: Guard's Silvered Chain Leggings"},
[251377]={"Plans: Protector's Silvered Chain Leggings"},
[251378]={"Plans: Acolyte's Silvered Chain Leggings"},
[251379]={"Plans: Crusader's Silvered Chain Leggings"},
[251380]={"Plans: Veteran's Silvered Chain Helm"},
[251381]={"Plans: Guard's Silvered Chain Helm"},
[251382]={"Plans: Protector's Silvered Chain Helm"},
[251383]={"Plans: Acolyte's Silvered Chain Helm"},
[251384]={"Plans: Crusader's Silvered Chain Helm"},
[252455]={"Defender's Leather Helm"},
[252456]={"Totemic Leather Helm"},
[252512]={"Brawler's Leather Helm"},
[252513]={"Trapper's Leather Helm"},
[252514]={"Stormrider's Leather Helm"},
[252515]={"Wisdom's Leather Helm"},
[252798]={"Pattern: Brawler's Leather Hood"},
[252799]={"Pattern: Trapper's Leather Hood"},
[252800]={"Pattern: Defender's Leather Hood"},
[252801]={"Pattern: Totemic Leather Hood"},
[252802]={"Pattern: Stormrider's Leather Hood"},
[252803]={"Pattern: Wisdom's Leather Hood"},
[252820]={"Pattern: Brawler's Leather Legguards"},
[252821]={"Pattern: Trapper's Leather Legguards"},
[252822]={"Pattern: Defender's Leather Kilt"},
[252823]={"Pattern: Totemic Leather Leggings"},
[252824]={"Pattern: Stormrider's Leather Kilt"},
[252825]={"Pattern: Wisdom's Leather Leggings"},
[253938]={"Pattern: Filigreed Pristine Leggings"},
[253940]={"Pattern: Filigreed Silky Leggings"},
[253942]={"Pattern: Filigreed Flame Leggings"},
[253944]={"Pattern: Filigreed Shadow Leggings"},
[253946]={"Pattern: Filigreed Pearly Leggings"},
[253948]={"Pattern: Filigreed Shining Leggings"},
[253976]={"Pattern: Filigreed Pristine Circlet"},
[253978]={"Pattern: Filigreed Silky Circlet"},
[253980]={"Pattern: Filigreed Flame Circlet"},
[253982]={"Pattern: Filigreed Shadow Circlet"},
[253984]={"Pattern: Filigreed Pearly Circlet"},
[253986]={"Pattern: Filigreed Shining Circlet"},
[273084]={"Cloak of Hermitic Bliss"},
[273088]={"Snake Eye Kaleidoscope"},
[273089]={"Slither Cord"},
[273137]={"Skum's Bucket"},
[273289]={"Ogre Loincloth"},
[273293]={"Bandsaw Wristbands"},
[273297]={"Goblin Hammer"},
[273298]={"Lookie's Spyglass"},
[273456]={"Cell Keeper's Claws"},
[273457]={"Sorcerer Collar"},
[273637]={"Blade of Silverlaine"},
[273643]={"Worgenbane Talisman"},
[273645]={"Blindwatcher's Sight"},
[273646]={"Half-Eaten Boots"},
[273647]={"Worgpelt Leggings"},
[273839]={"Spiked Shell Band"},
[273840]={"Cursed Murloc Eye"},
[273846]={"Twilight Lord Girdle"},
[274042]={"Skullduggery Belt"},
[274043]={"Irradiated Shield"},
[274068]={"Thermaplugg Medal of Honor"},
[274149]={"Thornweaver Drape"},
[274152]={"Roogug's Severed Head"},
[274155]={"Geomancer Headdress"},
[274158]={"Death Prophet Spine"},
[274159]={"Thorncursed Grips"},
[274160]={"Quilrager Throwing Axe"},
[274161]={"Quillord Mail Leggings"},
[274290]={"Painwalker Buckler"},
[274291]={"Polished Skullcap"},
[274292]={"Houndmaster Boomerang"},
[284715]={"First Mate Band"},
[285292]={"Dull Sawblade"},
[273804]={"Executioner Mantle"},
[273805]={"Blackrock Harness"},
[273806]={"Dark Horde Band"},
[273807]={"Demolition Girdle"},
[273808]={"Bridgebreaker Bindings"},
[273809]={"Hamhock's Cleaver"},
[273810]={"Ogre Grips"},
[273811]={"Repurposed Rack"},
[273824]={"Defias Jailbreakers"},
[273825]={"Red Wool Cloak"},
[273827]={"Debt Collector"},
[273829]={"Concealed Hand Crossbow"},
},
-- what the bosses carry (Wowhead's Dungeon Journal, saved by the user; it has no drop chances)
bossloot={
[2998]={{"Saltspine",{273022,273023,273024},{}},{"Shadetooth",{273027,273026,273025,273106},{}},{"Relic Guardian",{270866,270865,273028,273029,273030,273097},{}}},
[3065]={{"Faldrim Anvilmar",{271097,270227,271096},{}},{"Magmatus",{270230,271095,270231},{}},{"Plunder",{270229,270228,271098},{}},{"Durgen Dirgehammer",{274286,270256,270260,270261},{}}},
[2999]={{"Witherfang",{275443,271203,271202,271201},{}},{"The Baron",{280438,268518,271206,271204,271205},{}},{"Viktor the Vile",{271211,271212,271218},{}},{"The Abandoned",{271207,271216,271208},{}},{"Bjork",{271210,271217,271209},{}},{"Rath'mael",{271213,271215,271214,273085,273103},{}}},
[2959]={{"Atrexis the Grave Knight",{273036,273032,273033},{}},{"Arcane Anomaly",{273031,273034,273035},{}},{"Arcanic Enigma",{273045,273043,273044},{}},{"Unstable Sentinel",{273046,273047,273048,273099},{}},{"Mana Devourer",{273041,273042,273040},{}},{"Fel Ancient",{273038,273039,273037},{}},{"Lyn the Ignored",{273054,273055,273053},{}},{"Shade of the Archmage",{251961,273051,273052,273049,273103},{}}},
},
-- what Forever added to a classic boss's drops (no chances known)
lootAdded={
[33]={["Baron Silverlaine"]={273637},["Commander Springvale"]={273643},["Fenrus the Devourer"]={273646},["Odo the Blindwatcher"]={273645},["Rethilgore"]={273456,273457},["Wolf Master Nandos"]={273647}},
[34]={["Bazil Thredd"]={251375,251376,251378,251379,252455,252514,252515,252820,252821,252822,252824,252825,253976,253984,253986,273824,273825,273827,273829},["Bruegal Ironknuckle"]={251376,251378},["Hamhock"]={251375,251376,251377,251378,252455,252512,252513,252821,252822,252823,252825,253976,253978,253980,253982,253984,253986,273809,273810,273811},["Kam Deepfury"]={251375,251376,251378,251379,252455,252513,252514,252515,252820,252822,252823,252824,252825,253976,253978,253982,253986,273807,273808},["Targorr the Dread"]={251380,251381,251382,251383,251384,252800,252801,252802,252803,253938,253942,253944,253948,273804,273805,273806}},
[36]={["Captain Greenskin"]={251341,251360,251361,251364,252778,252779,252781,253902,253906,253912},["Cookie"]={251341,251360,251362,252778,252779,252781,252782,253906,253908,253910,253912,273298},["Edwin VanCleef"]={251380,251382,251383,252798,252799,252800,252801,252802,252803,253938},["Gilnid"]={251341,251360,251363,251364,252777,252778,252779,252780,252782,253902,253904,253906,253908,253910,273297},["Miner Johnson"]={252779},["Mr. Smite"]={251341,251361,251362,251363,252777,252778,252779,252780,252781,252782,253902,253906,253908,253910,284715},["Rhahk'Zor"]={251341,251360,251362,251363,251364,252778,252779,252780,252781,252782,253902,253906,253908,253910,253912,273289},["Sneed's Shredder"]={251341,251360,251361,251363,251364,252778,252780,252781,253902,253904,253908,253910,253912,273293,285292}},
[43]={["Kresh"]={273084},["Lady Anacondra"]={273088},["Lord Pythas"]={273089},["Skum"]={273137}},
[47]={["Agathelos the Raging"]={251375,251376,251377,251378,251379,252455,252456,252512,252513,252514,252515,252820,252821,252822,252824,252825,253978,253980,253982,253984,253986,274160},["Aggem Thorncurse"]={251375,251377,251379,252455,252456,252512,252515,252820,252821,252822,252823,252824,253976,253980,253982,253984,253986,274158,274159},["Blind Hunter"]={252512,252820,252821,253976,253984,253986},["Charlga Razorflank"]={251376,251377,251378,252455,252456,252512,252513,252514,252515,252820,252823,252824,253976,253978,253980,253982,253986},["Death Speaker Jargba"]={251375,251376,251377,251379,252455,252512,252513,252515,252820,252822,252823,252824,252825,253978,253980,253982,253984,253986},["Earthcaller Halmgar"]={251379,252455,252514,252820},["Overlord Ramtusk"]={251375,251376,251377,251378,251379,252513,252514,252515,252821,252822,252823,252824,252825,253976,253978,253980,253982,253984,253986,274161},["Roogug"]={251378,252455,252512,252515,252820,252821,252822,252824,253978,253982,274149,274152,274155}},
[48]={["Aku'mai"]={251375,251376,251377,251378,251379,252455,252456,252512,252514,252515,252820,252821,252822,252823,252824,253980,253982,253984,253986},["Gelihast"]={251375,251376,251377,251378,251379,252455,252456,252512,252513,252514,252515,252820,252821,252822,252823,252824,252825,253976,253978,253980,253982,253986,273840},["Ghamoo-ra"]={251380,251381,251382,251383,251384,252798,252800,252801,252803,253938,253940,253942,253944,253946,273839},["Lady Sarevess"]={251380,251381,251382,251383,251384,252798,252799,252800,252802,252803,253938,253940,253942,253944,253946,253948},["Old Serra'kis"]={251375,251376,251377,251378,251379,252455,252456,252515,252820,252821,252822,252823,252824,252825,253976,253978,253982,253986},["Twilight Lord Kelris"]={251375,251376,251377,251378,251379,252455,252456,252512,252513,252514,252515,252820,252821,252822,252823,252824,252825,253976,253980,253982,253984,253986,273846}},
[90]={["Crowd Pummeler 9-60"]={274068},["Dark Iron Ambassador"]={252514,253978},["Grubbis"]={274042,274043}},
[189]={["Arcanist Doan"]={273169,274293,252847,252899,252846,252845},["Azshir the Sleepless"]={251376,252456,252512,252513,252823,252824,252825,253976,253978,253980,253984,253986},["Bloodmage Thalnos"]={251375,251377,251379,252455,252456,252513,252514,252822,252823,252824,252825,253976,253978,253980,253982,253984,253986,274291},["Fallen Champion"]={251375,251378,251379,252456,252512,252513,252820,252821,253978,253984},["Houndmaster Loksey"]={273109,251378,252512,253984,274292},["Interrogator Vishas"]={251375,251376,251377,251378,251379,252455,252456,252513,252514,252515,252820,252821,252822,252823,252824,252825,253976,253978,253980,253982,253984,253986,274290},["Ironspine"]={252455,252512,252820,252824,253976}},
[389]={["Bazzalan"]={251341,251362,251363,252778,252780,252781,252782,253902,253904,253906,253908,253910,253912,273003,273005,273007},["Jergosh the Invoker"]={251341,251360,251361,251363,251364,252777,252778,252781,252782,253902,253904,253906,253908,253910,253912},["Oggleflint"]={251341,251360,251362,251363,251364,252777,252778,252780,252781,252782,253902,253906,253908,253910,253912,272996,272998,272999},["Taragaman the Hungerer"]={251341,251361,251362,251363,251364,252778,252779,252780,252781,252782,253902,253904,253908,253910,253912}},
},
}

-- The Riverglades (Forever's own zone, area 16591, map 2548) is not among the generated data's zones (Classic's),
-- so it joins them here, its box the game's own map box (Data\ReliefZones.lua [2548]); its continent number is
-- only read to match a capital, and it has none. Its givers' spots: world X and Y + 20000 yards, as every spawn,
-- after the zone's letter, which is known only once it has joined.
do
    local D = ns.WorldQuestData
    if D and D.zones then
        local at
        for i, z in ipairs(D.zones) do
            if z[2] == 16591 then at = i - 1 end
        end
        if not at then
            D.zones[#D.zones + 1] = { 2548, 16591, 1, { -9699.994, -6741.676, -6466.671, -1891.654, 0, 0, 1, 1 } }
            at = #D.zones - 1
        end
        -- (and Forever's three other zones of its own with quests, the user's yes, 6 Dec: "Yes of course add them":
        -- 297 givers stood there with nowhere to show. Boxes: UiMapAssignment's region, the game's map box. Zephra's
        -- Isle is a world of its own (map 2991): its continent number matches no capital, so no city box takes a
        -- spot of it; its spots are its own world's yards, read only with its own letter)
        local have = {}
        for _, z in ipairs(D.zones) do have[z[2]] = true end
        for _, z in ipairs({
            { 2482, 616, 1, { 3989.583, -4395.834, 6304.166, -922.916, 0, 0, 1, 1 } },      -- Mount Hyjal
            { 2652, 16651, 1, { -3266.666, -25, -1900, 2025, 0, 0, 1, 1 } },                -- Shen'dralas
            { 2521, 16593, 2991, { 1247.917, -1331.25, 4956.25, 4231.25, 0, 0, 1, 1 } },     -- Zephra's Isle
        }) do
            if not have[z[2]] then D.zones[#D.zones + 1] = z end
        end
        local letter = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(at + 1, at + 1)
        for id, xy in pairs({ [256418]="C8bDt7", [256710]="C9PDt7", [257558]="CqiDoe", [257591]="CqiDoe", [258023]="C6tEDw", [258570]="DAREBo" }) do
            local n = ns.ForeverQuestData.npcs[id]
            if n then n[4] = letter .. xy end
        end
    end
end
