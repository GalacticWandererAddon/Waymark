local _, ns = ...

-- What Wowhead's quest list (wowhead.com/forever/quests, new and changed in 1.60.1) says of a quest where our data
-- says nothing: 4 races (its side), 5 classes, 24 rewards { choices, items, copper }. Made by
-- tools/wowhead_list_bake.lua: don't edit by hand. Laid into ns.ForeverQuestData.fix where nothing else has set the
-- field: hand rows, the server's and the agreed fixes win. Forever only (WorldQuests.lua merges fix on Forever).
local Q = ns.ForeverQuestData
if not Q then return end
local wowhead = {
[3911]={[24]={{},{{12038,1}},24500}},  -- The Last Element
[9030]={[24]={{},{},19800}},  -- Anthion's Parting Words
[76160]={[24]={{},{{206177,1}}}},  -- Stalk With The Earthmother
[78088]={[24]={{},{},2500}},  -- A Strange Artifact
[78089]={[24]={{},{},2100}},  -- Advice From Stormwind
[78091]={[24]={{},{},2500}},  -- Earning Your Salt
[78092]={[24]={{},{},5500}},  -- It Must Be Destroyed
[78093]={[24]={{},{{277205,1}},2500}},  -- Return to Delgren
[78124]={[24]={{},{},125}},  -- Nar'thalas Almanac
[78127]={[24]={{},{},125}},  -- The Dalaran Digest
[78132]={[24]={{},{},3500}},  -- Dragonslayer's Helm
[78133]={[24]={{},{},3500}},  -- Dragonslayer's Shield
[78134]={[24]={{},{},3500}},  -- Dragonslayer's Lance
[78142]={[24]={{},{},125}},  -- Bewitchments and Glamours
[78143]={[24]={{},{},125}},  -- Secrets of the Dreamers
[78145]={[24]={{},{},125}},  -- Arcanic Systems Manual
[78146]={[24]={{},{},125}},  -- Goaz Scrolls
[78147]={[24]={{},{},125}},  -- Crimes Against Anatomy
[78148]={[24]={{},{},125}},  -- Runes of the Sorcerer-Kings
[78149]={[24]={{},{},125}},  -- Fury of the Land
[78150]={[24]={{{277203,1},{277204,1}},{},125}},  -- Friend of the Library
[78307]={[24]={{},{{203994,1},{277210,1}},3000}},  -- The Horn of Xelthos
[78699]={[24]={{},{{210979,1},{277246,1}},7500}},  -- The Eye of Bhossca
[78823]={[24]={{},{},2500}},  -- Terror of the Desert Skies
[78830]={[24]={{{277207,1},{277209,1}},{{211301,1}},10000}},  -- Terror of the Desert Skies
[79007]={[24]={{},{{2459,1},{3388,1}}}},  -- ... and that note you found
[79008]={[24]={{},{{2459,1},{3388,1}}}},  -- ... and that note you found
[79091]={[24]={{},{},125}},  -- Archmage Antonidas: The Unabridged Autobiography
[79092]={[24]={{},{},125}},  -- Archmage Theocritus' Research Journal
[79093]={[24]={{},{},125}},  -- Rumi of Gnomeregan: The Collected Works
[79094]={[24]={{},{},125}},  -- The Lessons of Ta'zo
[79095]={[24]={{},{},125}},  -- The Apothecary's Metaphysical Primer
[79096]={[24]={{},{},125}},  -- Ataeric: On Arcane Curiosities
[79097]={[24]={{},{},125}},  -- Baxtan: On Destructive Magics
[79192]={[24]={{{2901,1},{3334,1}},{{1652,1},{4470,1},{4471,1},{221498,1}}}},  -- Stepping Stones
[79229]={[24]={{},{},2500}},  -- Highway Robbery
[79242]={[24]={{{277208,1},{277223,1},{277235,1}},{{212553,1}},10000}},  -- No Honor Among Thieves
[79358]={[24]={{},{},6000}},  -- Storm, Earth, and Fire
[79361]={[24]={{},{},6000}},  -- Storm, Earth, and Fire
[79362]={[5]=64},  -- Grant's Shield
[79363]={[5]=64},  -- Silvia's Sword
[79366]={[24]={{{212994,1},{212996,1},{212997,1}},{},5000}},  -- Heed My Call
[79442]={[24]={{{280607,1},{280605,1},{280604,1}},{{213086,1},{280696,1}}}},  -- The Tempest's Weapons
[79492]={[4]=4294967373},  -- Metzen the Reindeer
[79495]={[4]=8589934770},  -- Metzen the Reindeer
[79535]={[24]={{},{},350}},  -- Basilisks: Should Petrification be Feared?
[79536]={[24]={{{281634,1},{281635,1}},{},350}},  -- Greater Friend of the Library
[79677]={[24]={{},{},5000}},  -- A Quick Grocery Run
[79678]={[24]={{},{{213103,1},{213105,1}},5000}},  -- Taste Testing
[79947]={[24]={{},{},350}},  -- Geomancy: The Stone-Cold Truth
[79948]={[24]={{},{},350}},  -- Defensive Magics 101
[79949]={[24]={{},{},350}},  -- A Web of Lies: Debunking Myths and Legends
[79950]={[24]={{},{},350}},  -- Demons and You
[79951]={[24]={{},{},350}},  -- Mummies: A Guide to the Unsavory Undead
[79952]={[24]={{},{},350}},  -- RwlRwlRwlRwl!
[79974]={[24]={{},{{5432,1},{20709,1}}}},  -- Wet Job
[79976]={[24]={{},{{211527,1},{216619,1}}}},  -- This Must Be The Place
[79980]={[24]={{{3463,1},{217314,1},{217315,1}},{{3464,1},{3465,1},{216619,1}}}},  -- Scramble
[80001]={[24]={{},{{4471,1}}}},  -- Rekindle
[80241]={[4]=4294967373},  -- The Origins of Smithing
[80411]={[24]={{},{},10413}},  -- The Talisman of Kazdor
[80454]={[24]={{},{},8225}},  -- One Last Drop
[80455]={[24]={{},{{217736,1},{219343,1}},14500}},  -- Biding Our Time
[81570]={[24]={{},{{9622,1},{5016,1}},3500}},  -- Jarl Needs a Blade
[81764]={[24]={{},{},8225}},  -- The Mysterious Merchant
[81765]={[24]={{},{},10325}},  -- Elrick, Paladin of the Silver Hand
[81766]={[24]={{},{},10413}},  -- The Bloody Missive
[81790]={[24]={{},{},16752}},  -- Materials of Significance
[81885]={[24]={{},{},13919}},  -- The Ritual
[81900]={[24]={{},{},4000}},  -- The Burning Beast
[81917]={[24]={{},{},15263}},  -- Chains That Bind
[81919]={[24]={{},{{219345,1},{220217,1}},16500}},  -- Brought to Heel
[81924]={[24]={{},{{219326,1},{220360,1}},14500}},  -- Wisdom of the Guardians
[81947]={[24]={{},{},600}},  -- Sanguine Sorcery
[81949]={[24]={{},{},600}},  -- Legends of the Tidesages
[81952]={[24]={{},{},600}},  -- Everyday Etiquette
[81953]={[24]={{},{},600}},  -- Stonewrought Design
[81954]={[24]={{},{},600}},  -- Venomous Journeys
[81955]={[24]={{},{},600}},  -- A Mind of Metal
[81956]={[24]={{},{},600}},  -- Conjurer's Codex
[82062]={[24]={{},{{221316,1},{216619,3},{221315,1}},8500}},  -- Ever After
[82068]={[24]={{},{},17867}},  -- Fight the Nightmare Incursions
[82135]={[24]={{},{{221518,1}}}},  -- The Price of Hope
[82208]={[24]={{{277254,1},{277258,1},{277260,1}},{},600}},  -- Greater Friend of the Library
[82656]={[4]=8589934770},  -- Wild Leather Vest
[82657]={[4]=4294967373,[5]=1036},  -- Wild Leather Vest
[82662]={[4]=4294967373},  -- The Way of the Weaponsmith
[83934]={[24]={{},{},24900}},  -- Show Me the Money!
[84124]={[24]={{},{{208222,1},{226680,1}},9000}},  -- Legacy of Valor
[84135]={[24]={{},{{226856,1}}}},  -- Beach Bot
[84146]={[24]={{},{{226697,1}}}},  -- Red Bag Blues
[84147]={[4]=4294967373,[5]=1025},  -- An Earnest Proposition
[84148]={[4]=4294967373,[24]={{{226885,1},{226889,1}},{{226885,1}}}},  -- An Earnest Proposition
[84149]={[4]=4294967373,[24]={{{226929,1}},{{226929,1}}}},  -- An Earnest Proposition
[84151]={[4]=4294967373},  -- An Earnest Proposition
[84152]={[4]=4294967373,[24]={{{226830,1},{226835,1}},{{226830,1}}}},  -- An Earnest Proposition
[84153]={[4]=4294967373,[24]={{{226907,1},{226913,1}},{{226907,1}}}},  -- An Earnest Proposition
[84154]={[4]=4294967373},  -- An Earnest Proposition
[84155]={[5]=1024},  -- An Earnest Proposition
[84156]={[24]={{{226885,1},{226889,1}},{{226885,1}}}},  -- An Earnest Proposition
[84159]={[24]={{{226830,1},{226835,1}},{{226830,1}}}},  -- An Earnest Proposition
[84160]={[24]={{{227001,1},{227009,1},{227017,1},{227025,1}},{}}},  -- An Earnest Proposition
[84161]={[24]={{{226907,1},{226913,1}},{{226907,1}}}},  -- An Earnest Proposition
[84164]={[24]={{{227341,1},{227342,1}},{{226883,1},{226888,1}}}},  -- Just Compensation
[84168]={[24]={{{227348,1},{227349,1}},{{226828,1},{226832,1}}}},  -- Just Compensation
[84169]={[24]={{{227354,1},{227355,1}},{{226911,1},{226905,1}}}},  -- Just Compensation
[84172]={[24]={{{227341,1},{227342,1}},{{226883,1},{226888,1}}}},  -- Just Compensation
[84175]={[24]={{{227348,1},{227349,1}},{{226828,1},{226832,1}}}},  -- Just Compensation
[84176]={[24]={{{227350,1},{227351,1},{227352,1},{227353,1}},{}}},  -- Just Compensation
[84177]={[24]={{{227354,1},{227355,1}},{{226911,1},{226905,1}}}},  -- Just Compensation
[84180]={[24]={{{227366,1},{227367,1}},{{226881,1},{226882,1},{226884,1}}}},  -- Anthion's Parting Words
[84184]={[24]={{{227373,1},{227374,1}},{{226831,1},{226827,1},{226826,1}}}},  -- Anthion's Parting Words
[84185]={[24]={{{227379,1},{227380,1}},{{226908,1},{226910,1},{226912,1}}}},  -- Anthion's Parting Words
[84188]={[24]={{{227366,1},{227367,1}},{{226881,1},{226882,1},{226884,1}}}},  -- Anthion's Parting Words
[84191]={[24]={{{227373,1},{227374,1}},{{226831,1},{226827,1},{226826,1}}}},  -- Anthion's Parting Words
[84192]={[24]={{{227375,1},{227376,1},{227377,1},{227378,1}},{}}},  -- Anthion's Parting Words
[84193]={[24]={{{227379,1},{227380,1}},{{226908,1},{226910,1},{226912,1}}}},  -- Anthion's Parting Words
[84196]={[24]={{{227388,1},{227389,1}},{{226887,1},{226886,1}}}},  -- Saving the Best for Last
[84200]={[24]={{{227395,1},{227396,1}},{{226829,1},{226825,1}}}},  -- Saving the Best for Last
[84201]={[24]={{{227401,1},{227402,1}},{{226909,1},{226906,1}}}},  -- Saving the Best for Last
[84204]={[24]={{{227388,1},{227389,1}},{{226887,1},{226886,1}}}},  -- Saving the Best for Last
[84207]={[24]={{{227395,1},{227396,1}},{{226829,1},{226825,1}}}},  -- Saving the Best for Last
[84208]={[24]={{{227397,1},{227398,1},{227399,1},{227400,1}},{}}},  -- Saving the Best for Last
[84209]={[24]={{{227401,1},{227402,1}},{{226909,1},{226906,1}}}},  -- Saving the Best for Last
[84211]={[24]={{},{{227285,1}}}},  -- Poacher's Den
[84213]={[24]={{},{{208424,1},{226678,1}}}},  -- Rift Away
[84318]={[24]={{},{},15750}},  -- Oi!
[84319]={[24]={{},{},17050}},  -- Oh No Ye Don't!
[84330]={[24]={{},{},23144}},  -- A Wee Bit O' Necromancy
[84332]={[24]={{{227935,1}},{{227935,1}}}},  -- A Thane's Gratitude
[84377]={[24]={{},{},43350}},  -- End of the Dark Horde
[84394]={[24]={{{281637,1},{281636,1},{277202,1}},{},900}},  -- Greater Friend of the Library
[84395]={[24]={{},{},900}},  -- Undead Potatoes
[84396]={[24]={{},{},900}},  -- Magma or Lava?
[84397]={[24]={{},{},900}},  -- Northern Kalimdor - A Comprehensive Guide
[84398]={[24]={{},{},900}},  -- A Study of the Light
[84399]={[24]={{},{},900}},  -- Ka-Boom!
[84400]={[24]={{},{},900}},  -- The Knight and the Lady
[84401]={[24]={{},{},900}},  -- Scourge: Undead Menace or Misunderstood?
[84402]={[24]={{},{},900}},  -- Necromancy 101
[84551]={[4]=4294967373},  -- The Light and How To Swing It
[84555]={[4]=4294967373,[24]={{},{},29850}},  -- Nostro's Compendium
[85712]={[4]=8589934770},  -- The Art of the Armorsmith
[85713]={[4]=4294967373},  -- The Art of the Armorsmith
[86574]={[24]={{},{{281251,1}},1700}},  -- Stonetalon Supply Run
[86576]={[24]={{},{{281252,1}},2000}},  -- Bloodfury Trinkets
[86577]={[24]={{},{},16783}},  -- A Sampling of Putrescence
[86585]={[24]={{{281253,1},{281254,1}},{},900}},  -- Banner of the Fallen
[86611]={[24]={{},{},4000}},  -- Stag Lord's Bauble
[86612]={[24]={{},{},4000}},  -- Stag Lord's Bauble
[86613]={[24]={{},{},1000}},  -- Excavation Tools
[86614]={[24]={{},{{281256,1}},1200}},  -- Silver of the Waves
[86615]={[24]={{},{},800}},  -- Treaty Obligations
[86616]={[24]={{},{},8350}},  -- Repurposed Totems
[86620]={[24]={{},{},11531}},  -- Fledgling Rescue
[86746]={[24]={{},{},13990}},  -- The Legashi Threat
[86757]={[24]={{},{},2500}},  -- Slowing the Orc Advance
[86758]={[24]={{},{{281257,1}},800}},  -- Twisting the Knife
[86776]={[24]={{},{{3576,10}},2500}},  -- Ingredients for the Forge
[86777]={[4]=8589934770},  -- Master Feardred
[86784]={[24]={{},{{279939,1}},175}},  -- Sticks and Bones
[86791]={[4]=8589934770},  -- Missing Blackmaw Scouts
[86792]={[4]=8589934770,[24]={{},{},13763}},  -- Thinning Their Forces
[86796]={[4]=8589934770,[24]={{},{},14513}},  -- Later, Satyr
[86797]={[4]=8589934770},  -- Return to Rageroar
[86804]={[24]={{},{},8394}},  -- An Unlikely Source
[86814]={[24]={{{260183,1},{260184,1},{260185,1}},{},4000}},  -- Blackmaw Counter-Offensive
[86925]={[24]={{},{},11156}},  -- Toil and Trouble
[86926]={[24]={{},{},11156}},  -- Felfire Burn, Cauldron Bubble
[87295]={[24]={{},{},10200}},  -- Deflective Surface
[87346]={[24]={{},{},13419}},  -- Chieftain Bloodmaw
[87491]={[24]={{},{},2500}},  -- Spark of Freedom
[87492]={[24]={{},{},16783}},  -- Uncanny Crystal
[87494]={[24]={{{281261,1},{281262,1}},{},8500}},  -- Microcrystal Contamination
[87760]={[24]={{},{{5996,5},{6372,5}},1200}},  -- Holy Diver
[88756]={[24]={{},{{6714,5}},3000}},  -- Bring Back a Bang
[88807]={[24]={{},{},8350}},  -- Slay the Spitelash
[88809]={[24]={{},{},12700}},  -- Preserving Eldarath
[88812]={[24]={{},{},16783}},  -- Reclaiming Ravencrest
[88857]={[24]={{},{},5000}},  -- Saving a Sentinel
[88884]={[24]={{},{},10200}},  -- Highborne Tablets
[88917]={[24]={{},{},10200}},  -- Slithering Looters
[89001]={[24]={{},{},6600}},  -- Home on the Range
[89038]={[24]={{},{},15002}},  -- A Monumental Task
[89228]={[24]={{},{},8350}},  -- Winter Frontier Fishery
[89470]={[24]={{},{},8500}},  -- Ill Tidings
[90647]={[24]={{},{},17719}},  -- The Staff of the Mountain
[90702]={[24]={{},{},20029}},  -- Disturbed Grave
[90789]={[24]={{},{},19800}},  -- Scalebeard
[90865]={[24]={{},{},17050}},  -- Eyes of the Watchers
[91282]={[24]={{},{},100}},  -- A Second Home
[91285]={[24]={{{246164,1},{246165,1}},{},400}},  -- Murlocs at the Gates
[91294]={[24]={{},{},200}},  -- Touring the Grounds
[91316]={[24]={{{246265,1}},{},400}},  -- Making Repairs
[91317]={[24]={{},{},500}},  -- The Tarnished
[91488]={[24]={{},{},6600}},  -- Home on the Range
[91497]={[24]={{},{},11156}},  -- Seals of the Sin'dorei
[91500]={[24]={{},{},9975}},  -- An Explosive Gambit
[91531]={[24]={{{10709,1},{11120,1},{287075,1}},{},4000}},  -- Revenge Exacted
[91548]={[24]={{{260186,1},{260195,1},{260196,1}},{},16500}},  -- Vek'zol
[91568]={[24]={{},{},9781}},  -- Long Walks on the Beach
[91569]={[24]={{},{},8394}},  -- Blue Gold
[91685]={[24]={{{260172,1},{260178,1},{260179,1}},{},16500}},  -- Ley of the Land
[91688]={[24]={{},{},900}},  -- To the Summit of Eternity
[91698]={[24]={{},{},12788}},  -- Barkskin Breakout
[91724]={[24]={{},{},175}},  -- Delicate Instruments
[91725]={[24]={{},{},85}},  -- Stolen Enchanting Supplies
[91738]={[24]={{},{},85}},  -- An Apple Treat
[91740]={[24]={{},{},400}},  -- Croaky's Head
[91741]={[24]={{},{},8}},  -- Nibbled-On Book
[91743]={[24]={{{247846,1},{247841,1},{247840,1}},{},17}},  -- Rascally Rodents
[91746]={[24]={{},{},500}},  -- Elmpaw's Head
[91751]={[24]={{},{},110}},  -- Rough Wolf Pelts
[91752]={[24]={{},{},100}},  -- The Big Picture
[91753]={[24]={{},{},85}},  -- An Enchanting Lesson
[91755]={[24]={{},{},16167}},  -- Leaves to Ligatures
[91772]={[24]={{},{},55}},  -- Shhh! We're Hunting Kobolds
[91775]={[24]={{},{{279936,1}},250}},  -- Book Return
[91777]={[24]={{{248008,1},{248007,1},{248006,1},{248005,1},{276685,1}},{},350}},  -- Rare Books
[91858]={[24]={{},{},350}},  -- Diplomatic Incident
[91859]={[24]={{},{},350}},  -- A Curious Pair
[91860]={[24]={{},{},350}},  -- A Grim Fate
[91862]={[24]={{},{},1400}},  -- Lumina Windsinger
[91883]={[24]={{},{},13800}},  -- Spear of the Skylord
[92009]={[24]={{},{},14500}},  -- Crate Expectations
[92017]={[24]={{},{},15956}},  -- Cleansing Winds
[92100]={[24]={{},{},12788}},  -- Anywhere But Here
[92101]={[24]={{},{},17050}},  -- Lifted by Legacy
[92109]={[24]={{{118,5},{249905,1}},{},175}},  -- My First Alchemy Set
[92110]={[24]={{},{{4597,1},{4596,1}},175}},  -- My First Real Potion
[92147]={[24]={{},{},20029}},  -- Highfeather Helper
[92169]={[24]={{},{},31769}},  -- Paying Back the Pact
[92317]={[24]={{},{},12788}},  -- Stolen Life
[92343]={[24]={{},{},13419}},  -- Get to the Roots of It
[92344]={[24]={{},{},13419}},  -- Get to the Roots of It
[92461]={[24]={{{257281,1},{257280,1}},{},15}},  -- Harmony in Balance
[92462]={[24]={{},{},35}},  -- Infestation Investigation
[92463]={[24]={{{263408,1},{263409,1},{263410,1}},{},100}},  -- The Cirrusfly Queen
[92465]={[24]={{},{},50}},  -- Agitators
[92470]={[24]={{{258882,1},{257282,1},{257283,1},{257276,1},{273879,1}},{},100}},  -- Foul Matriarch
[92489]={[24]={{{251962,1},{279849,1}},{},10000}},  -- Power Overwhelming
[92515]={[24]={{},{{256935,1}},125}},  -- The Problem With Prideclaws
[92516]={[24]={{},{},175}},  -- Hippogryph Harassment
[92517]={[24]={{{263421,1},{263422,1},{263423,1}},{},175}},  -- The Criminal Element
[92519]={[24]={{{6453,1},{255721,1}},{}}},  -- Ward Restocking
[92550]={[24]={{{263424,1},{263425,1},{263426,1}},{},225}},  -- Havoc in the Highlands
[92551]={[24]={{},{},225}},  -- Stolen Supplies
[92553]={[24]={{},{{263511,1},{263509,5}},65}},  -- Restocking the Larders
[92594]={[24]={{},{},12542}},  -- Kindling, Kinda
[92645]={[24]={{{263335,1},{263336,1},{263337,1}},{},300}},  -- Breaking the Breaker
[92646]={[24]={{{263405,1},{263406,1},{263407,1},{273875,1}},{},1000}},  -- Confront Lorthuna
[92706]={[24]={{},{},2500}},  -- WANTED: Bruuz
[92707]={[24]={{},{},6500}},  -- The Giant in the Den
[92742]={[24]={{},{},250}},  -- Testing the Wells
[92744]={[24]={{},{},250}},  -- Murloc Gills
[92745]={[24]={{},{},300}},  -- The State of the Mines
[92749]={[24]={{},{},200}},  -- A Dynamite Plan
[92753]={[24]={{},{},1000}},  -- Destruction in Deadmines
[92754]={[24]={{{250979,1},{250985,1}},{},1800}},  -- A New Need for Shadow Protection
[92755]={[24]={{{249486,1},{249489,1}},{},1800}},  -- Mysterious Mysticism
[92814]={[24]={{{254682,1},{253974,1}},{},1800}},  -- I Need a Tailor
[92817]={[24]={{{252833,1},{252883,1}},{},1800}},  -- Leather Technique
[92818]={[24]={{{251390,1},{251458,1}},{},1800}},  -- Big, No, MASSIVE Iron Axes
[92833]={[24]={{},{},33900}},  -- Ve'han's Fall
[92834]={[24]={{{263401,1},{263402,1},{263403,1}},{},400}},  -- Avenged Tenfold
[92840]={[24]={{},{{263404,1},{3382,5}},400}},  -- Catching Wind
[92841]={[4]=8589934770},  -- Valley of Bones
[92842]={[4]=4294967373},  -- A Cousin Abroad
[92844]={[4]=8589934770,[24]={{},{},3000}},  -- Mountain of Bones
[92846]={[4]=8589934770},  -- Outcast Necromancers
[92847]={[4]=8589934770},  -- Corrupting Tears
[92850]={[24]={{},{},700}},  -- The Missing Scholar
[92858]={[24]={{},{{277253,1}},3000}},  -- WANTED: Ohk'zi
[92867]={[24]={{{280505,1},{278567,1}},{},4500}},  -- Ground to Keep
[92873]={[4]=8589934770},  -- Proof of Concept
[92878]={[24]={{{277220,1},{277216,1},{277221,1}},{},3000}},  -- Lost for Words
[92893]={[4]=8589934770},  -- No Mercy for the Weak
[92894]={[4]=8589934770},  -- Bone Raising
[92909]={[24]={{},{},500}},  -- Harvesting the Harvesters
[92910]={[24]={{},{},350}},  -- Harvesting the Harvesters
[92914]={[24]={{},{},3000}},  -- Strange Pylons
[92947]={[24]={{},{},500}},  -- Making Our Move
[92960]={[24]={{},{},22713}},  -- Siphoned Ephemeral Essence
[93035]={[4]=8589934770},  -- Ravaging Ravagers
[93037]={[4]=8589934770},  -- Outing Outcasts
[93044]={[4]=4294967373},  -- A Cleansing Cry
[93058]={[4]=8589934770},  -- Saving Our Own
[93062]={[4]=8589934770},  -- Bone Burying
[93066]={[4]=8589934770,[24]={{},{},6000}},  -- Bristleback Retreat
[93072]={[24]={{},{},3000}},  -- Long-Term Solutions
[93122]={[4]=8589934770},  -- Checking Things Out
[93125]={[4]=8589934770,[24]={{},{},4500}},  -- Going Home
[93163]={[24]={{},{},14554}},  -- Heart of the Obliterator
[93165]={[24]={{{263306,1},{263307,1},{263308,1}},{},400}},  -- Mercy Falls on Deaf Ears
[93176]={[24]={{},{{280456,1}},3500}},  -- My Little Friends
[93188]={[4]=8589934770},  -- Return to Orgrul
[93196]={[4]=8589934770},  -- Khan Jehn
[93317]={[24]={{},{{263513,1},{263512,5}},200}},  -- Crab Season
[93318]={[24]={{{257943,1},{257255,1}},{},600}},  -- WANTED: Vulgara the Insatiable
[93319]={[24]={{},{},175}},  -- Pilfered Windstones
[93406]={[24]={{},{},10875}},  -- Unfrozen Deliveries
[93407]={[24]={{},{},23300}},  -- A Thorn in the Paw
[93422]={[24]={{},{},29400}},  -- Blackthorne Blackout
[93429]={[24]={{},{},1800}},  -- Blood of My Blood
[93465]={[24]={{},{},5000}},  -- Notes on Draenethyst
[93521]={[24]={{},{},2300}},  -- Challenger of the Gods
[93547]={[24]={{},{{275649,1}},2300}},  -- A Thorny Solution
[93552]={[24]={{{247840,1},{247841,1},{247846,1}},{{255663,3}},75}},  -- Harvesting Windstones
[93567]={[24]={{},{},4500}},  -- Ends Meet
[93574]={[24]={{{271810,1},{271811,1},{271812,1}},{},13000}},  -- Corpsefeeder's Carapace
[93584]={[24]={{},{},24300}},  -- Cult Closure
[93601]={[24]={{},{},600}},  -- Passing the Blame
[93604]={[24]={{},{},6500}},  -- Agamaggan's Blood
[93609]={[24]={{{272184,1},{272185,1}},{},13000}},  -- Forlorn Necklace
[93644]={[24]={{},{},6500}},  -- Tattered Journal
[93685]={[24]={{},{},29965}},  -- To Serve Kum'isha
[93686]={[4]=4294967373},  -- Kum'isha's Endeavors
[93739]={[24]={{},{{286426,1}},600}},  -- Exploring the Horde
[93825]={[24]={{},{},15750}},  -- Barkbound Blessings
[93826]={[24]={{},{},17719}},  -- Deal Dread to Deadwood
[93827]={[24]={{},{},21175}},  -- Windswept Wards
[93832]={[24]={{},{},12788}},  -- Shatter the Stonewatchers
[93833]={[24]={{},{},11813}},  -- Wicked Wisdom
[93835]={[24]={{{263405,1},{263406,1},{263407,1},{273875,1}},{},1000}},  -- Confront Lorthuna
[93927]={[24]={{},{},225}},  -- A Last Request
[93948]={[24]={{},{},150}},  -- Deliver the Signet
[93949]={[24]={{},{},225}},  -- Bugged
[93951]={[24]={{},{},125}},  -- A Little Beauty
[93952]={[24]={{},{},11813}},  -- Balance Through Strength
[93958]={[24]={{},{},500}},  -- The Inner Sanctum
[93963]={[24]={{},{{286427,1}},600}},  -- Exploring the Alliance
[93971]={[24]={{{275040,1},{275041,1}},{},13000}},  -- Farholde Scouting Report
[94004]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Elixir of Ogre's Strength
[94212]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Elixir of Wisdom
[94213]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Lesser Mana Potion
[94214]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Shadow Protection Potion
[94215]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Free Action Potion
[94216]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Elixir of Lesser Agility
[94217]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Lesser Troll's Blood Elixir
[94218]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Elixir of Defense
[94219]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Draught of Water Breathing
[94220]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Pearl-Handled Dagger
[94221]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Golden Rod
[94222]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Iridescent Hammer
[94223]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Silver Skeleton Key
[94224]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Heavy Bronze Mace
[94225]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Rough Bronze Leggings
[94226]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Green Iron Gauntlets
[94227]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Big Bronze Knife
[94228]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Green Iron Boots
[94229]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Ornate Spyglass
[94230]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Explosive Sheep
[94231]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Moonsight Rifle
[94232]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Minor Recombobulator
[94233]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Practice Lock
[94234]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Shadow Goggles
[94235]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Gnomish Universal Remote
[94236]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Big Bronze Bomb
[94237]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Crafted Solid Shot
[94238]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Heavy Leather Ball
[94239]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Fine Leather Pants
[94240]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Herbalist's Gloves
[94241]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Dark Leather Tunic
[94242]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Pilferer's Gloves
[94243]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Heavy Quiver
[94244]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Dark Leather Shoulders
[94245]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Barbaric Gloves
[94246]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Red Whelp Gloves
[94247]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Lesser Wizard's Robe
[94248]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Blue Overalls
[94249]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Azure Silk Hood
[94250]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Small Silk Pack
[94251]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Phoenix Pants
[94252]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Red Woolen Boots
[94253]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Colorful Kilt
[94254]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Greater Adept's Robe
[94255]={[24]={{},{{284584,1}}}},  -- Craftsman's Writ: Spider Silk Slippers
[94256]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Frost Protection Potion
[94257]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Lesser Invisibility Potion
[94258]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Lesser Stoneshield Potion
[94259]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Nature Protection Potion
[94260]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Catseye Draught
[94261]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Great Rage Potion
[94262]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Mana Potion
[94263]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Fire Protection Potion
[94264]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Shadow Oil
[94265]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Goblin Rocket Fuel
[94266]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Elixir of Agility
[94267]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Wildvine Potion
[94268]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Steel Plate Helm
[94269]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Inlaid Mithril Cylinder
[94270]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Steel Weapon Chain
[94271]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Ornate Mithril Shoulders
[94272]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Blue Glittering Axe
[94273]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Moonsteel Broadsword
[94274]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Golden Scale Coif
[94275]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Solid Sharpening Stone
[94277]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Truesilver Rod
[94279]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Heavy Mithril Axe
[94280]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Mechanical Dragonling
[94281]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Advanced Target Dummy
[94282]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Craftsman's Monocle
[94283]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Goblin Land Mine
[94284]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Catseye Ultra Goggles
[94285]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Unstable Trigger
[94286]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Flash Bomb
[94287]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Fire Goggles
[94288]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Mithril Frag Bomb
[94289]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Gyromatic Micro-Adjuster
[94290]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Mechanical Repair Kit
[94291]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Dark Iron Bomb
[94292]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Comfortable Leather Hat
[94293]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Guardian Cloak
[94294]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Dusky Bracers
[94295]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Wild Leather Helmet
[94296]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Wild Leather Shoulders
[94297]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Quickdraw Quiver
[94298]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Swift Boots
[94299]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Nightscape Shoulders
[94300]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Big Voodoo Mask
[94301]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Big Voodoo Robe
[94302]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Turtle Scale Breastplate
[94303]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Thick Leather Ammo Pouch
[94304]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Mageweave Bag
[94305]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Shadoweave Gloves
[94306]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Crimson Silk Robe
[94307]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Shadoweave Robe
[94308]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Enchanted Mageweave Pouch
[94309]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Star Belt
[94310]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Black Mageweave Vest
[94311]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Red Mageweave Pants
[94312]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Orange Martial Shirt
[94313]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: White Bandit Mask
[94314]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Cindercloth Robe
[94315]={[24]={{},{{284585,1}}}},  -- Craftsman's Writ: Earthen Silk Belt
[94316]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Potion of Demonslaying
[94317]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Dreamless Sleep Potion
[94318]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Greater Fire Protection Potion
[94319]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Draught of Detect Demon
[94320]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Gift of Arthas
[94322]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Limited Invulnerability Potion
[94323]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Major Rejuvenation Potion
[94324]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Distilled Firewater
[94326]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Radiant Belt
[94327]={[4]=8589934770,[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Orcish War Leggings
[94328]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Mithril Spurs
[94333]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Ebon Shiv
[94334]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Masterwork Target Dummy
[94335]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Green Lens
[94336]={[4]=8589934770,[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Lifelike Mechanical Toad
[94337]={[4]=8589934770},  -- Craftsman's Writ: Gnomish Alarm-O-Bot
[94338]={[4]=8589934770},  -- Craftsman's Writ: Goblin Jumper Cables XL
[94339]={[4]=8589934770},  -- Craftsman's Writ: Field Repair Bot 74A
[94340]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Truesilver Transformer
[94341]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Sniper Scope
[94346]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Runic Leather Headband
[94347]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Wicked Leather Bracers
[94348]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Chimeric Vest
[94350]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Runic Leather Bracers
[94351]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Frostsaber Boots
[94352]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Wizardweave Turban
[94353]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Runecloth Bag
[94354]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Runecloth Boots
[94355]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Tuxedo Jacket
[94356]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Felcloth Boots
[94358]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Shadoweave Mask
[94360]={[24]={{},{{284586,1}}}},  -- Craftsman's Writ: Soul Pouch
[94411]={[24]={{{263411,1},{263412,1}},{},100}},  -- Meddlesome Mages
[94413]={[24]={{},{{263428,1},{2454,1}},125}},  -- A Magical Affront
[94440]={[24]={{},{},500}},  -- A Lesson in Divinity
[94483]={[24]={{},{},3500}},  -- Show Them How It's Done
[94535]={[24]={{},{},4500}},  -- Bristle Hills Bandits
[94568]={[24]={{},{},400}},  -- The Cult's True Plans
[94614]={[24]={{},{},2000}},  -- Freshwater Fiends
[94672]={[24]={{},{},5500}},  -- Encroaching Twilight
[94745]={[24]={{},{},6500}},  -- Carving a Path
[94842]={[24]={{},{},2000}},  -- Unsavory Plant Food
[94885]={[24]={{},{},2500}},  -- Field Marshal's Log
[94889]={[24]={{},{},3000}},  -- Carving a Path
[94923]={[24]={{},{},2000}},  -- Hats Off
[94924]={[24]={{},{},2500}},  -- Hunting the Hunters
[94963]={[24]={{},{},5000}},  -- Biting the Hand
[94968]={[24]={{{279852,1},{279480,1},{279853,1}},{},13000}},  -- Eye of Mugg
[94973]={[24]={{},{},5500}},  -- Krol'dok Moulding
[94974]={[24]={{},{{267089,1}},5500}},  -- Key Ingredients
[94980]={[24]={{},{},5500}},  -- Krol'dok Moulding
[94981]={[24]={{},{{267089,1}},5500}},  -- Key Ingredients
[94982]={[24]={{{279852,1},{279853,1},{279480,1}},{},13000}},  -- Eye of Mugg
[94992]={[24]={{},{},2000}},  -- Rescue Roundup
[94997]={[24]={{},{},5500}},  -- Lingering Essence
[94998]={[24]={{{279850,1}},{},5500}},  -- Curios of Curiosity
[95063]={[24]={{{275043,1},{275044,1},{275045,1}},{},13000}},  -- Bloodmaster's Ring
[95065]={[24]={{{6290,5},{5095,5}},{},250}},  -- Fishin' Time
[95108]={[24]={{},{},12788}},  -- Mystic Mix
[95118]={[24]={{},{},4000}},  -- Saltwater Savages
[95119]={[24]={{},{},6000}},  -- Unfriendly Competition
[95120]={[24]={{},{{274963,1}},3000}},  -- WANTED: Old Rot-Chum
[95122]={[24]={{},{},3000}},  -- Unchecked Expansion
[95124]={[24]={{},{},6500}},  -- Admiral Lamora
[95140]={[24]={{},{{267369,1}}}},  -- Old Fire-Eye
[95184]={[24]={{},{},2000}},  -- The Sharpest of Blades
[95217]={[24]={{},{{277673,1}},175}},  -- The Quarry's Smith
[95248]={[24]={{},{},900}},  -- To the Summit of Eternity
[95254]={[24]={{},{{16766,5}},3000}},  -- WANTED: Trapclaw
[95262]={[24]={{},{},13919}},  -- The Secret Prison
[95264]={[24]={{{279833,1},{279831,1},{279474,1}},{},8000}},  -- Shaw Needs To Know
[95285]={[24]={{},{},2000}},  -- Right Place, Wrong Time
[95309]={[24]={{},{},13919}},  -- No Orc Left Behind
[95314]={[24]={{},{},350}},  -- That Shadowvale Green Elixir
[95317]={[24]={{},{},15750}},  -- Notation, Notation, Notation
[95319]={[24]={{},{},15750}},  -- Crystalline Collection
[95328]={[24]={{},{},600}},  -- Whispering Horror Residue
[95378]={[24]={{},{},19113}},  -- The Hydra's Head
[95379]={[24]={{},{},19113}},  -- A Revenge So Sweet
[95380]={[24]={{},{},15750}},  -- A Prolific Source
[95384]={[24]={{},{{277256,1}},5000}},  -- Partial Mystical Notes
[95385]={[24]={{},{{277211,1}},6000}},  -- Torn Mystical Scroll
[95424]={[24]={{},{},5500}},  -- Might Makes Right
[95427]={[24]={{},{},2500}},  -- Twilight No More!
[95454]={[24]={{},{},13919}},  -- The Honor of the Kor'kron
[95508]={[24]={{{269716,1},{269717,1},{269742,1}},{}}},  -- Unwelcome Guests
[95534]={[24]={{},{{277206,1}},4000}},  -- Strahnbrad Mystery
[95555]={[24]={{},{},10413}},  -- Corrupted Nature
[95562]={[24]={{},{},2500}},  -- Cut Off the Heads
[95568]={[24]={{},{},10875}},  -- Seeds for a New Season
[95569]={[24]={{},{},14500}},  -- Hope for Hatchlings
[95599]={[24]={{},{},5500}},  -- The Old Key
[95613]={[24]={{},{},3000}},  -- Keeping the Light On
[95621]={[24]={{},{},1000}},  -- Trouble in the Valley
[95697]={[24]={{{280766,1},{280805,1}},{{250077,5},{250185,1}}}},  -- Changing Tastes
[95748]={[24]={{},{},5000}},  -- The Gurubashi Legends of Old
[95751]={[24]={{},{},10413}},  -- Odd Totems
[95753]={[24]={{},{},3000}},  -- Challenge of the Desert Wolf
[95770]={[24]={{},{},5000}},  -- Locating the Lost City
[95771]={[24]={{},{{270298,1}},350}},  -- A Taste of Darkness
[95773]={[24]={{},{},4000}},  -- Enemies in the Water
[95774]={[24]={{},{},900}},  -- Her Name Is Olgra
[95776]={[24]={{{279888,1},{279889,1}},{},13000}},  -- The Only Good Brinescale...
[95786]={[24]={{},{},5000}},  -- An Acquaintance in Southshore
[95787]={[24]={{},{},15000}},  -- Take Two With Water
[95789]={[24]={{{279882,1},{279930,1}},{},10000}},  -- Shady Saltseers
[95793]={[24]={{},{},20556}},  -- Stemming the Demon Tide
[95798]={[24]={{{279879,1},{279878,1}},{},3500}},  -- The Web of Magic
[95799]={[24]={{{279880,1},{279881,1}},{{272124,1}},3500}},  -- Findings for the Explorer's League
[95803]={[24]={{},{},500}},  -- A Token of Good Faith
[95809]={[24]={{{280766,1}},{{2459,1},{280766,1}}}},  -- Heartwoven
[95816]={[24]={{},{},900}},  -- Sign Me Up!
[95817]={[24]={{},{},900}},  -- Rotgath Stonebeard
[95818]={[24]={{{270877,1},{270878,1},{270880,1},{270881,1},{270882,1},{270883,1}},{{270868,1}},9000}},  -- A Quick Craft
[95819]={[24]={{},{},900}},  -- Sign Me Up!
[95820]={[24]={{},{},900}},  -- Karolek
[95821]={[24]={{{270877,1},{270878,1},{270880,1},{270881,1},{270882,1},{270883,1}},{{270870,1}},9000}},  -- A Quick Craft
[95924]={[24]={{{279903,1},{279905,1}},{},9000}},  -- Panic at the Digsite
[95935]={[24]={{},{},12000}},  -- Hail the Dragonslayer
[95936]={[24]={{},{},12000}},  -- Hail the Dragonslayer
[95951]={[24]={{},{},2000}},  -- Fetch 'n' Fletch
[95999]={[24]={{{277218,1},{277234,1},{277226,1}},{},3500}},  -- WANTED: Incinerator Gar'im
[96020]={[24]={{},{},3500}},  -- Playing with Fire
[96078]={[24]={{{279885,1},{279886,1},{279887,1}},{{270312,1},{270313,1}},3500}},  -- you 
[96135]={[24]={{},{},5000}},  -- Heed My Call
[96136]={[24]={{},{{5178,1}},3500}},  -- Call of Air
[96204]={[24]={{},{},1400}},  -- The Windshaper's Wrath
[96222]={[24]={{{6773,1},{6774,1},{6788,1},{6789,1}},{{254432,10}},11500}},  -- Khan Hratha
[96241]={[24]={{},{},2500}},  -- Talkin' bout Toxins, Mon
[96255]={[24]={{},{},25438}},  -- Amalgamated Marrow
[96262]={[24]={{},{},11813}},  -- Prickly Pinecones
[96264]={[24]={{},{},3500}},  -- Elemental Aid
[96294]={[24]={{},{},1400}},  -- A Darker Truth
[96296]={[24]={{},{},12788}},  -- Fetid Corruption
[96332]={[24]={{{279824,1},{279826,1},{279829,1}},{},8000}},  -- A Little Payback
[96337]={[24]={{},{{274041,1}}}},  -- More Valuable Than Gold
[96376]={[24]={{{279450,1}},{}}},  -- State Secrets
[96377]={[24]={{{279450,1}},{}}},  -- State Secrets
[96379]={[24]={{{279450,1}},{}}},  -- State Secrets
[96381]={[24]={{{279825,1},{279826,1},{279829,1}},{},8000}},  -- A Bit of Wet Work
[96391]={[24]={{},{},700}},  -- Underground Map
[96393]={[24]={{{279894,1},{279895,1},{279896,1}},{},800}},  -- Old Ironforge Incursion
[96394]={[24]={{{279897,1},{280095,1}},{},700}},  -- The Restless Dead
[96403]={[24]={{{279898,1},{280096,1}},{},700}},  -- Important Heirlooms
[96529]={[24]={{},{},18400}},  -- A Shaw Deal
[96602]={[24]={{},{},6500}},  -- More Unstable Magic
[96603]={[24]={{},{},33900}},  -- Unstable Magic
[96609]={[24]={{{276903,1},{276904,1}},{{276896,1}},15500}},  -- A Taste of Home
[96616]={[24]={{},{},11813}},  -- Herbs for the Bruised and Weary
[96770]={[24]={{},{},13000}},  -- The Witch Doctor's Head
[96771]={[24]={{},{},6500}},  -- Vengeance of the Highborne
[96772]={[24]={{},{},16752}},  -- The Dragon's Journal
[96773]={[24]={{},{},5500}},  -- The Coldbringer's Eye
[96774]={[24]={{},{},10000}},  -- Ancient Gurubashi Idol
[96775]={[24]={{},{},6500}},  -- Zum'rah's Head
[96776]={[24]={{},{},13781}},  -- An'she's Radiance
[96779]={[24]={{},{},1700}},  -- Syndicate Sabotage
[96782]={[24]={{},{},2000}},  -- Covert Extraction
[96784]={[4]=8589934770,[24]={{},{},4000}},  -- Master of Disguise
[96785]={[4]=8589934770},  -- Ain't No Telling
[96786]={[4]=8589934770,[24]={{},{},7500}},  -- The Syndicate Sting
[96797]={[24]={{},{},12225}},  -- The Orphan
[96798]={[24]={{},{},15263}},  -- Into the Darkness
[96799]={[24]={{},{},4000}},  -- A Heavy Responsibility
[96800]={[24]={{{276898,1},{276899,1}},{},4500}},  -- Past Due
[96811]={[24]={{},{},15263}},  -- Escaping the Shadows
[96812]={[24]={{{276900,1},{276901,1},{276902,1}},{},16500}},  -- Thicker Than Water
[96833]={[4]=4294967373},  -- Venom Maws
[96873]={[24]={{},{},110}},  -- A Pain in the Neck
[96874]={[24]={{},{{277673,1}},175}},  -- This Is Spinal Axe
[96875]={[24]={{},{{277716,1}},175}},  -- Beasts of Thunder Ridge
[96876]={[24]={{},{},110}},  -- Ukor's Lost Pack
[96877]={[24]={{},{},250}},  -- Halikor's Hoof
[96895]={[24]={{},{},250}},  -- The Argent Emissary
[96957]={[24]={{},{},12788}},  -- Bone Sweet Bone
[96971]={[24]={{},{},13800}},  -- To Outfox a Demon
[96986]={[24]={{{251963,1},{251965,1}},{},10000}},  -- The Grave Knight
[96987]={[24]={{{279845,1},{279846,1}},{}}},  -- Opportunistic Education
[96991]={[24]={{},{},13800}},  -- Trail Assist
[97001]={[24]={{},{},15750}},  -- Sawyer's Legacy
[97003]={[24]={{{276886,1},{276887,1},{276888,1},{276889,1}},{},5000}},  -- Chol'aruk the Ravener
[97005]={[24]={{{276886,1},{276887,1},{276888,1},{276889,1}},{},5000}},  -- Chol'aruk the Ravener
[97009]={[24]={{},{},18400}},  -- Maerion's Misery
[97048]={[24]={{{277224,1},{277232,1},{277214,1}},{},4500}},  -- Returning to Port
[97049]={[24]={{{279932,1},{279902,1}},{},9000}},  -- Essence of Seeping Slimes
[97130]={[24]={{},{},5000}},  -- Ancient Gurubashi Secrets
[97168]={[24]={{},{},14850}},  -- Material Assistance
[97173]={[24]={{},{},22713}},  -- Blackmaw Magic
[97176]={[24]={{},{},19800}},  -- Exorcising Terrordale
[97178]={[4]=8589934770},  -- Ott of Tarren Mill
[97180]={[24]={{},{},19800}},  -- Ott's Finest Work
[97182]={[24]={{},{},14850}},  -- An Offering of Vengeance
[97183]={[4]=8589934770,[24]={{},{},24900}},  -- Blessed Arcanite Barding
[97185]={[24]={{},{},29850}},  -- Justice and Retribution
[97196]={[24]={{},{},5500}},  -- The Coldbringer's Eye
[97197]={[24]={{},{},20108}},  -- Fragment of the Firelands
[97198]={[24]={{},{},27456}},  -- Blackmaw Magic
[97236]={[24]={{},{},100}},  -- Fang of Githyiss
[97237]={[24]={{{20709,1},{1179,5}},{},100}},  -- Shelf Picked
[97244]={[24]={{},{},350}},  -- Call of Fire
[97253]={[24]={{},{{277332,1}},700}},  -- Parts and Pieces
[97257]={[24]={{},{{5176,1},{263412,1}},350}},  -- Call of Fire
[97263]={[24]={{},{},8}},  -- Your Package Has Arrived
[97264]={[24]={{},{},17050}},  -- Shardtooth Pulling
[97265]={[24]={{{277514,1},{277515,1}},{},3500}},  -- Hate the Hatefury
[97281]={[4]=8589934770},  -- A Simmering Storm
[97282]={[4]=8589934770,[24]={{{281274,1},{287060,1}},{{281274,1}}}},  -- Stormy Potential
[97284]={[24]={{},{},6500}},  -- Vahlarriel's Vengeance
[97289]={[24]={{},{},1300}},  -- Unending Torment
[97290]={[24]={{{279867,1},{279865,1},{279864,1}},{},1300}},  -- Unending Torment
[97291]={[24]={{},{},1300}},  -- Unending Torment
[97292]={[24]={{},{},1300}},  -- Unending Torment
[97327]={[24]={{},{},24300}},  -- Blackmaw Pouches
[97328]={[24]={{},{},1800}},  -- Anything of Value
[97331]={[24]={{},{},3500}},  -- Zimmix's Great Escape
[97403]={[24]={{},{},18400}},  -- Two-Headed Ravagers
[97485]={[24]={{},{{281040,5}},175}},  -- Traditions of the Bluff
[97530]={[24]={{},{{281282,1}},3500}},  -- Dunemaul Dues
[97538]={[24]={{},{},2000}},  -- Pigments for Paints
[97539]={[24]={{},{},4000}},  -- Silky Sutures
[97540]={[24]={{},{},6213}},  -- Oasis
[97558]={[24]={{{281283,1},{281284,1},{281285,1}},{},300}},  -- Hides for the Forsaken
[97617]={[24]={{},{},2500}},  -- Safety Checks
[97663]={[24]={{},{},2500}},  -- Supplies and Studies
[97821]={[24]={{},{{277844,1}},4500}},  -- Mirage Mirror
[97883]={[24]={{},{},900}},  -- End of the Dark Horde
[97884]={[24]={{},{{280943,1}},5000}},  -- look
[97891]={[24]={{},{},800}},  -- Prompt Potion Runner
[97914]={[24]={{},{},90}},  -- Expanding Horizons
[97916]={[5]=3},  -- Camping 101: Blacksmithing
[97926]={[24]={{},{{282286,1}},90}},  -- Making Do
[97928]={[5]=69},  -- Camping 101: Blacksmithing
[97946]={[5]=1036},  -- Camping 101: Leatherworking
[97952]={[5]=3},  -- Camping 101: Blacksmithing
[97973]={[5]=1156},  -- Camping 101: Tailoring
[97977]={[24]={{},{},50}},  -- Nature's Call
[97979]={[24]={{},{},8}},  -- The Goddess Provides
[97985]={[24]={{},{},6500}},  -- Thundering Hearts
[98021]={[24]={{},{},300}},  -- Journey to Sentinel Hill
[98024]={[24]={{},{},300}},  -- Journey to the Crossroads
[98025]={[24]={{{281289,1},{287062,1}},{{281289,1}}}},  -- WANTED: Jai'vhanel
[98042]={[24]={{},{},900}},  -- It's All Fun and Games Until...
[98059]={[24]={{},{},1100}},  -- Hillsbrad's Hoard
[98070]={[24]={{},{},2500}},  -- Stop the Screeching
[98093]={[24]={{{279391,1},{287064,1}},{{279391,1}}}},  -- Field to Clear
[98156]={[24]={{},{{281295,1}},1300}},  -- Packaged Pristine Pelts
[98197]={[24]={{},{},1400}},  -- Spoils of War
[98209]={[24]={{},{},1300}},  -- Bloom of the Heavens
[98215]={[24]={{},{},6500}},  -- Dragon Scales, Post Burnt Tails
[98231]={[24]={{},{},6500}},  -- Active Ingredient
[98233]={[24]={{},{{281308,1}},5500}},  -- Sword in the Slime
[98240]={[24]={{},{},1300}},  -- Crimson Crate Delivery
[98251]={[24]={{},{},800}},  -- Never Coming Back
[98291]={[24]={{},{},1400}},  -- Death to the Dragonmaw
[98298]={[24]={{},{{281315,1}},800}},  -- Arugal's Folly
[98299]={[24]={{},{},1200}},  -- Stop the Spread
[98300]={[24]={{},{},1700}},  -- Word to Ironforge
[98310]={[24]={{{281319,1},{281320,1},{281321,1}},{},1600}},  -- Gleaning Our Future
[98321]={[24]={{},{},45}},  -- Flintfire's Shipment
[98325]={[24]={{},{},900}},  -- Blood and Thunder
[98386]={[24]={{},{},700}},  -- Alther's Mill
[98387]={[24]={{},{},1300}},  -- Blackrock Blockade
[98418]={[24]={{},{},2100}},  -- Shared Fury
[98423]={[24]={{},{},1600}},  -- The Treaty of Understanding
[98461]={[24]={{},{},125}},  -- Unrequited Love
[98476]={[24]={{},{},6500}},  -- More Unstable Magic
[98477]={[24]={{},{},33900}},  -- Unstable Magic
[98529]={[4]=8589934770},  -- Junkboxes Needed
[98815]={[24]={{{2545,1},{3561,1},{3681,1}},{},1200}},  -- Highland Hides
[98823]={[24]={{{271766,1},{271767,1},{271719,1}},{},6000}},  -- Earthen Echo
[98824]={[24]={{{271766,1},{271767,1},{271716,1}},{},6000}},  -- Prehistoric Prism
[98830]={[24]={{},{},19800}},  -- The Broken Glaive
[98887]={[24]={{},{},4500}},  -- Conflict at Darkspear Islands
[98889]={[24]={{},{},7000}},  -- Conflict at Darkspear Islands
[98891]={[24]={{},{},22713}},  -- Conflict at Darkspear Islands
[98893]={[24]={{},{},24300}},  -- Conflict at Darkspear Islands
[98895]={[24]={{},{},4500}},  -- Darkspear Islands Clash
[98897]={[24]={{},{},7000}},  -- Darkspear Islands Clash
[98899]={[24]={{},{},22713}},  -- Darkspear Islands Clash
[98901]={[24]={{},{},24300}},  -- Darkspear Islands Clash
[98903]={[24]={{},{},9000}},  -- The Battle for Darkspear Islands!
[98904]={[24]={{},{},11185}},  -- The Battle for Darkspear Islands!
[98905]={[24]={{},{},28800}},  -- The Battle for Darkspear Islands!
[98906]={[24]={{},{},9000}},  -- The Battle for Darkspear Islands!
[98907]={[24]={{},{},11185}},  -- The Battle for Darkspear Islands!
[98908]={[24]={{},{},28800}},  -- The Battle for Darkspear Islands!
[98918]={[24]={{},{},43350}},  -- Conquering the Isles
[98919]={[24]={{},{},43350}},  -- Conquering the Island
[99050]={[24]={{},{},85}},  -- The Great Tree Provides
[99051]={[24]={{},{},300}},  -- Threat from Below
[99073]={[4]=4294967373},  -- Easing Suffering
[99080]={[24]={{},{},200}},  -- Drive Them Out
[99128]={[24]={{},{},85}},  -- Slimy Menace
[99144]={[24]={{},{},175}},  -- Seeking Refuge
[99194]={[24]={{},{},19800}},  -- A Donation of Runecloth
[99199]={[24]={{},{},19800}},  -- A Donation of Runecloth
[99234]={[4]=4294967373},  -- Brawl at the Maul
[99267]={[4]=4294967373},  -- An Unfortunate End
[99411]={[24]={{},{},175}},  -- Kyle's Gone Missing!
[99435]={[24]={{},{},29850}},  -- The Great Masquerade
}
Q.fix = Q.fix or {}
for id, fields in pairs(wowhead) do
    local row = Q.fix[id] or {}
    for i, v in pairs(fields) do
        if row[i] == nil then row[i] = v end
    end
    Q.fix[id] = row
end
