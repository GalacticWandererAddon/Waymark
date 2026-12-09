local _, ns = ...

-- Where the sources agree our classic quest rows are wrong on Forever: fields set right, by the row's field
-- number (3 level needed, 4 races, 5 classes, 9 what leads in, 16 givers, 17 turn-ins). Made by
-- tools/quest_agreed_fixes.py: don't edit by hand. Values from the server's own quest record and AllTheThings
-- (github.com/ATTWoWAddon/AllTheThings; MIT, see LICENSES/AllTheThings-LICENSE.txt); QuestieDB only confirms.
-- Laid into ns.ForeverQuestData.fix where a hand fix or the server's own (Data/ForeverSwept.lua) has none.
local Q = ns.ForeverQuestData
if not Q then return end
local agreed = {
[26]={[4]=4294967304,[16]={{4217}}},  -- A Lesson to Learn
[27]={[4]=8589934624,[16]={{3033}}},  -- A Lesson to Learn
[30]={[4]=8589934752},  -- Trial of the Sea Lion
[31]={[4]=8589934752},  -- Aquatic Form
[46]={[9]={39}},  -- Bounty on Murlocs
[109]={[16]={{237,233,240,261,294,963}}},  -- Report to Gryan Stoutmantle
[425]={[9]={91921}},  -- Ivar the Foul
[473]={[9]={455}},  -- Report to Captain Stoutfist
[526]={[9]={321}},  -- Lightforge Ingots
[566]={[9]={549}},  -- WANTED: Baron Vardus
[587]={[9]={597}},  -- Up to Snuff
[961]={[9]={949}},  -- Onu is Meditating
[972]={[9]={220}},  -- Water Sapta
[1097]={[16]={{514,415}}},  -- Elmore's Task
[1267]={[16]={{4968}}},  -- The Missing Diplomat
[1428]={[9]={1427}},  -- Continued Threat
[1434]={[9]={1432}},  -- Befouled by Satyr
[1464]={[9]={1525}},  -- Fire Sapta
[1523]={[16]={{5906}}},  -- Call of Fire
[1559]={[9]={705}},  -- Flash Bomb Recipe
[1684]={[16]={{3657,3598,2151}}},  -- Elanaria
[1700]={[4]=1},  -- Grimand Elmore
[2771]={[9]={2764}},  -- A Good Head On Your Shoulders
[2772]={[9]={2764}},  -- The World At Your Feet
[2773]={[9]={2764}},  -- The Mithril Kid
[3090]={[4]=2},  -- Tainted Parchment
[3096]={[9]={364}},  -- Encrypted Scroll
[3097]={[9]={364}},  -- Hallowed Scroll
[3098]={[9]={364}},  -- Glyphic Scroll
[3645]={[16]={{7406}},[17]={{7406}}},  -- Membership Card Renewal
[3647]={[16]={{7944}},[17]={{7944}}},  -- Membership Card Renewal
[3903]={[9]={18}},  -- Milly Osworth
[4103]={[9]={5882}},  -- Salve via Hunting
[4104]={[9]={5883}},  -- Salve via Mining
[4105]={[9]={5884}},  -- Salve via Gathering
[4106]={[9]={5885}},  -- Salve via Skinning
[4107]={[9]={5886}},  -- Salve via Disenchanting
[4108]={[4]=178,[9]={5887},[16]={{9529}},[17]={{9529}}},  -- Salve via Hunting
[4109]={[4]=178,[9]={5888},[16]={{9529}},[17]={{9529}}},  -- Salve via Mining
[4110]={[4]=178,[9]={5889},[16]={{9529}},[17]={{9529}}},  -- Salve via Gathering
[4111]={[4]=178,[9]={5890},[16]={{9529}},[17]={{9529}}},  -- Salve via Skinning
[4112]={[4]=178,[9]={5891},[16]={{9529}},[17]={{9529}}},  -- Salve via Disenchanting
[4122]={[9]={4082}},  -- Grark Lorkrub
[4342]={[9]={4341}},  -- Kharan's Tale
[4493]={[9]={162}},  -- March of the Silithid
[4736]={[4]=77},  -- In Search of Menara Voidrender
[4737]={[4]=178},  -- In Search of Menara Voidrender
[4882]={[9]={4741}},  -- Guarding Secrets
[4967]={[4]=178},  -- Knowledge of the Orb of Orahil
[4968]={[4]=77},  -- Knowledge of the Orb of Orahil
[5057]={[4]=178},  -- Past Endeavors
[5143]={[9]={2853}},  -- Tribal Leatherworking
[5148]={[9]={2860}},  -- Tribal Leatherworking
[5237]={[16]={{10838}},[17]={{10838}}},  -- Mission Accomplished!
[5238]={[16]={{10837}},[17]={{10837}}},  -- Mission Accomplished!
[5519]={[9]={5518}},  -- The Gordok Ogre Suit
[5625]={[4]=68},  -- Garments of the Light
[5626]={[4]=68},  -- In Favor of the Light
[5634]={[4]=4,[16]={{376}}},  -- Desperate Prayer
[5635]={[4]=4,[16]={{377}}},  -- Desperate Prayer
[5636]={[4]=4},  -- Desperate Prayer
[5637]={[4]=4,[16]={{1226}}},  -- Desperate Prayer
[5638]={[4]=4},  -- Desperate Prayer
[5639]={[4]=4},  -- Desperate Prayer
[5641]={[16]={{11406}}},  -- Chastise
[5643]={[16]={{4606}}},  -- Shadowguard
[5644]={[16]={{3044}}},  -- Dark Sacrifice
[5645]={[16]={{376}}},  -- Chastise
[5646]={[16]={{6018}}},  -- Dark Sacrifice
[5647]={[16]={{11401}}},  -- Chastise
[5654]={[16]={{3706}}},  -- Hex of Weakness
[5655]={[16]={{11407}}},  -- Hex of Weakness
[5656]={[16]={{3044}}},  -- Hex of Weakness
[5657]={[16]={{4606}}},  -- Hex of Weakness
[5658]={[16]={{4606}}},  -- Touch of Weakness
[5661]={[16]={{11407}}},  -- Touch of Weakness
[5663]={[16]={{3044}}},  -- Touch of Weakness
[5672]={[16]={{11401}}},  -- Elune's Grace
[5676]={[16]={{376}}},  -- Arcane Feedback
[5679]={[16]={{4606}}},  -- Dark Sacrifice
[5680]={[16]={{6018}}},  -- Shadowguard
[5882]={[4]=77,[9]={4101},[16]={{9528}},[17]={{9528}}},  -- Salve via Hunting
[5883]={[4]=77,[9]={4101},[16]={{9528}},[17]={{9528}}},  -- Salve via Mining
[5884]={[4]=77,[9]={4101},[16]={{9528}},[17]={{9528}}},  -- Salve via Gathering
[5885]={[4]=77,[9]={4101},[16]={{9528}},[17]={{9528}}},  -- Salve via Skinning
[5886]={[4]=77,[9]={4101},[16]={{9528}},[17]={{9528}}},  -- Salve via Disenchanting
[5887]={[9]={4102}},  -- Salve via Hunting
[5888]={[9]={4102}},  -- Salve via Mining
[5889]={[9]={4102}},  -- Salve via Gathering
[5890]={[9]={4102}},  -- Salve via Skinning
[5891]={[9]={4102}},  -- Salve via Disenchanting
[5923]={[16]={{4218}}},  -- Heeding the Call
[5924]={[16]={{5505}}},  -- Heeding the Call
[5925]={[16]={{3602}}},  -- Heeding the Call
[5926]={[16]={{6746}}},  -- Heeding the Call
[5927]={[16]={{6929}}},  -- Heeding the Call
[5928]={[16]={{3064}}},  -- Heeding the Call
[6068]={[16]={{3407}}},  -- The Hunter's Path
[6069]={[16]={{11814}}},  -- The Hunter's Path
[6070]={[16]={{3038}}},  -- The Hunter's Path
[6074]={[16]={{5116}}},  -- The Hunter's Path
[6121]={[4]=77},  -- Lessons Anew
[6122]={[4]=77},  -- The Principal Source
[6123]={[4]=77},  -- Gathering the Cure
[6125]={[4]=77},  -- Power over Poison
[6126]={[4]=178},  -- Lessons Anew
[6127]={[4]=178},  -- The Principal Source
[6128]={[4]=178},  -- Gathering the Cure
[6129]={[4]=178},  -- Curing the Sick
[6130]={[4]=178},  -- Power over Poison
[6606]={[4]=178},  -- A Little Luck
[6721]={[4]=8},  -- The Hunter's Path
[6722]={[16]={{1231}}},  -- The Hunter's Path
[7022]={[16]={{13433}}},  -- Greatfather Winter is Here!
[7023]={[16]={{13435}}},  -- Greatfather Winter is Here!
[7164]={[9]={7163}},  -- Honored Amongst the Clan
[7165]={[9]={7164}},  -- Earned Reverence
[7201]={[9]={3906}},  -- The Last Element
[7483]={[9]={7481,7482}},  -- Libram of Rapidity
[7484]={[9]={7481,7482}},  -- Libram of Focus
[7485]={[9]={7481,7482}},  -- Libram of Protection
[7498]={[5]=8},  -- Garona: A Study on Stealth and Treachery
[7499]={[5]=1},  -- Codex of Defense
[7500]={[5]=128},  -- The Arcanist's Cookbook
[7501]={[5]=2},  -- The Light and How To Swing It
[7502]={[5]=256},  -- Harnessing Shadows
[7503]={[5]=4},  -- The Greatest Race of Hunters
[7504]={[5]=16},  -- Holy Bologna: What the Light Won't Tell You
[7505]={[5]=64},  -- Frost Shock and You
[7506]={[5]=1024},  -- The Emerald Dream...
[7507]={[5]=3},  -- Nostro's Compendium
[7508]={[5]=3},  -- The Forging of Quel'Serrar
[7509]={[5]=3},  -- The Forging of Quel'Serrar
[7633]={[9]={7632}},  -- An Introduction
[7644]={[4]=77},  -- Blessed Arcanite Barding
[8228]={[16]={{15116}},[17]={{15116}}},  -- Could I get a Fishing Flier?
[8229]={[16]={{15119}},[17]={{15119}}},  -- Could I get a Fishing Flier?
[8545]={[4]=178},  -- The Horde Needs Mithril Bars!
[8582]={[4]=178},  -- The Horde Needs Purple Lotus!
[8588]={[4]=178},  -- The Horde Needs Heavy Leather!
[8590]={[4]=178},  -- The Horde Needs Thick Leather!
[8600]={[4]=178},  -- The Horde Needs Rugged Leather!
[8607]={[4]=178},  -- The Horde Needs Mageweave Bandages!
[8609]={[4]=178},  -- The Horde Needs Runecloth Bandages!
[8613]={[4]=178},  -- The Horde Needs Spotted Yellowtail!
[8904]={[4]=178},  -- Dangerous Love
[8981]={[4]=178},  -- Gift Giving
[9094]={[16]={{16786}},[17]={{16786}}},  -- Argent Dawn Gloves
[9250]={[5]=1424},  -- Frame of Atiesh
[9261]={[4]=77},  -- Investigate the Scourge of Ironforge
[9262]={[4]=77},  -- Investigate the Scourge of Darnassus
[9263]={[4]=178},  -- Investigate the Scourge of Orgrimmar
[9264]={[4]=178},  -- Investigate the Scourge of Thunder Bluff
[95189]={[3]=15},  -- Crest of Lordaeron
[95195]={[3]=15},  -- Bloodied Insignia
[95204]={[3]=15},  -- Crest of Lordaeron
[95216]={[3]=15},  -- The New Plague
[95250]={[3]=15},  -- Abominable Creatures
[97288]={[3]=15},  -- Unending Torment
[97289]={[3]=15},  -- Unending Torment
[97290]={[3]=15},  -- Unending Torment
[97291]={[3]=15},  -- Unending Torment
[97292]={[3]=15},  -- Unending Torment
}
Q.fix = Q.fix or {}
for id, fields in pairs(agreed) do
    local row = Q.fix[id] or {}
    for i, v in pairs(fields) do
        if row[i] == nil then row[i] = v end
    end
    Q.fix[id] = row
end
