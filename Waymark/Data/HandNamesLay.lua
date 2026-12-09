local _, ns = ...

-- Which way a lake's or a river's name runs, measured from the painted water (the Lab). Written by
-- tools/hand_names_lay.py: do not edit. [uiMap][name] = { angle (degrees, y down), x, y (the water's
--   middle, art pixels of the map's 1002 x 668), length along (art pixels) }
ns.HandNamesLay = {
    [1412] = {
        ["Stonebull Lake"] = { -39.9, 476.9, 400.3, 158.5 },
    },
    [1429] = {
        ["Crystal Lake"] = { -86.9, 521.4, 392.3, 284.9 },
        ["Mirror Lake"] = { -21.4, 218.5, 408.8, 144.4 },
        ["Mirror Lake Orchard"] = { -21.4, 218.5, 408.8, 144.4 },
        ["Thunder Falls"] = { -32.8, 207.2, 410.1, 128.1 },
    },
    [1438] = {
        ["Lake Al'Ameth"] = { -18.8, 554.8, 464.3, 135.9 },
        ["Pools of Arlithrien"] = { 61.7, 404.5, 438.2, 39.2 },
        ["Wellspring Lake"] = { -85.8, 432.2, 228.4, 154.1 },
        ["Wellspring River"] = { -76.8, 434.7, 194.0, 73.8 },
    },
    [1439] = {
        ["Cliffspring Falls"] = { 47.8, 559.7, 233.6, 28.0 },
        ["Wildbend River"] = { -8.0, 442.9, 494.4, 113.0 },
    },
    [1440] = {
        ["Iris Lake"] = { -71.4, 459.9, 323.0, 92.0 },
        ["Mystral Lake"] = { 6.1, 493.2, 472.1, 91.4 },
        ["Southfury River"] = { -91.9, 952.9, 473.7, 456.0 },
    },
    [1442] = {
        ["Blackwolf River"] = { 13.7, 683.1, 351.9, 146.1 },
        ["Cragpool Lake"] = { 48.9, 662.3, 315.0, 178.2 },
    },
    [1444] = {
        ["Jademir Lake"] = { -72.0, 506.5, 83.8, 145.2 },
        ["Verdantis River"] = { 57.2, 629.9, 343.2, 41.0 },
        ["Wildwind Lake"] = { 67.0, 761.9, 301.2, 136.8 },
    },
    [1447] = {
        ["Southfury River"] = { -74.3, 107.1, 505.6, 445.7 },
    },
    [1448] = {
        ["Bloodvenom River"] = { -8.0, 278.0, 354.0, 128.8 },
    },
    [1452] = {
        ["Frostfire Hot Springs"] = { 18.7, 370.4, 250.4, 22.1 },
    },
}
