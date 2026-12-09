local _, ns = ...
-- made by tools\hatch_clumps.py: the hatching's dash segments on Media\Marks\HatchClumps (do not edit by hand).
-- A cell is `cell` art px square, `px` texture px an art px; cells left to right, `cols` a row. A kind: its
-- slant (degrees up from the map's x), its length along the line (art px), the anchor (where in its cell the
-- segment starts, art px from the cell's top left), the cells (0-based), keep (the chance a thin kind's piece
-- is laid), dashes (its dashes on average, before thinning: the count Hatch() of 30 Nov capped at 700)
ns.HatchClumps = { file = "HatchClumps", cell = 16, px = 3, cols = 10, w = 512, h = 512, kinds = {
    ["50f"] = { slant = 50, len = 14, ax = 3.500, ay = 13.362, keep = 1.000, dashes = 2.10, cells = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 } },
    ["50s"] = { slant = 50, len = 7, ax = 5.750, ay = 10.681, keep = 1.000, dashes = 1.00, cells = { 20, 21, 22, 23, 24, 25, 26, 27, 28, 29 } },
    ["32f"] = { slant = 32, len = 14, ax = 2.064, ay = 11.709, keep = 1.000, dashes = 2.14, cells = { 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43 } },
    ["32s"] = { slant = 32, len = 7, ax = 5.032, ay = 9.855, keep = 1.000, dashes = 1.00, cells = { 44, 45, 46, 47, 48, 49, 50, 51 } },
    ["32tf"] = { slant = 32, len = 14, ax = 2.064, ay = 11.709, keep = 0.625, dashes = 2.05, cells = { 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71 } },
    ["32ts"] = { slant = 32, len = 7, ax = 5.032, ay = 9.855, keep = 0.380, dashes = 1.00, cells = { 72, 73, 74, 75, 76, 77, 78, 79, 80, 81 } },
} }
