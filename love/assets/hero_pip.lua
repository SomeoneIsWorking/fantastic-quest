-- Pip, the small hero after the remake of 2006: red spikes of hair, light skin and more colours than FFA's three. The project's own drawing. A letter is
-- an ink; east is west turned over.
local HeroPip = {}

-- Each ink's colour, and the shade it has where the picture keeps to FFA's four.
HeroPip.INKS = {
    { "k", 0x1c1216, 3 },
    { "R", 0x8e1a20, 3 },
    { "r", 0xc8322e, 2 },
    { "o", 0xf0765e, 1 },
    { "s", 0xffdcb4, 1 },
    { "d", 0xdc9a6c, 2 },
    { "e", 0x34121a, 3 },
    { "w", 0xf2eaf2, 1 },
    { "v", 0x3a2e4c, 3 },
    { "V", 0x66527e, 2 },
    { "b", 0x4c68b8, 2 },
    { "B", 0x2a3668, 3 },
    { "c", 0x94b8e0, 1 },
    { "n", 0x98502a, 2 },
    { "N", 0x5c2c18, 3 },
    { "g", 0xb0a8b8, 2 },
}

HeroPip.POSES = {
    stand = {
        west = [[
......kk.kk.....
.....korkrokkk..
...kkrroorrrork.
...kroorrrRrrrrk
....kRrRrRrroRk.
.kk.kRssRrRrrrrk
kck..kseskRRrRk.
kbk.ksseskdRrRRk
kbk..kssssdkRkk.
kbkkvkddkwwwkk..
kbkssvVvkwggwk..
kBksskVVvkwwkk..
kBk.kkNcnkssk...
.kk..kvvvkdsk...
.....knnnnkk....
.....kkkkkk.....]],
        north = [[
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
...kRrorRrorRrk.
...kRrrRrrRrRk..
...kkRrRrRrRkk..
.kkkkkRkRkRkkkk.
kbbkwwvkkkvwwwsk
kbBkgvVVvVVvgkkk
kbBkvVVvVVvvkssk
kbBkNnnnnnnNkssk
.kkkvvvvkvvvkkk.
....knnkknnk....
....kkkkkkkk....]],
        south = [[
......kk.kk.....
....kkorkrrkk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
...kRsessesRRk..
...kRsesseskRk..
..kkkdssssdkkkk.
.kwwwkkddkvkcbbk
.kwgkvVvvVvkbbBk
ksskkvVVVVvkbbBk
kssdkNnccnNkbbBk
.kk.kvvkvvvkkBk.
....knnkknnkkk..
....kkkkkkkk....]],
    },
    walk = {
        west = [[
................
......kk.kk.....
.....korkrokkk..
...kkrroorrrork.
...kroorrrRrrrrk
....kRrRrRrroRk.
.kk.kRssRrRrrrrk
kck..kseskRRrRk.
kbk.ksseskdRrRRk
kbk..kssssdkRkk.
kbkkvkddkwwwkk..
kbkssvVVkwggwk..
kBkssNcnnkwksskk
kBkkkvvvvvkkdsk.
.kkknnvkkvvnkk..
...kkkkk.kkkkk..]],
        north = [[
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
...kRrorRrorRrk.
...kRrrRrrRrRk..
...kkRrRrRrRkk..
.kkkkkRkRkRkkkk.
kbbkwwvkkkvwwwk.
kbBkgvVVvVVvgksk
kbBkvVVvVVvvkssk
kbBkNnnnnnnkssk.
.kkkvvkkvvvkkk..
....kvvkkNNk....
....knnnkkk.....]],
        south = [[
......kk.kk.....
....kkorkrrkk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
...kRsessesRRk..
...kRsesseskRk..
..kkkdssssdkkkk.
.kwwwkkddkvkcbbk
.kkwgkVvvVvkbbBk
..ksskVVVVvkbbBk
..kssdNnccnkbbBk
...kkkvvkvvkkBk.
....kNNkkvvkkk..
.....kkknnnk....]],
    },
    swing_50 = {
        west = [[
................
...kk.kk........
..korkrokkk.....
kkrroorrrork....
kroorrrRrrrrk...
.kRrRrRrroRk....
.kRssRrRrrrk....
..kseskRRrRk....
.ksseskdRrkk....
.kkssssdkwwwk...
kssksddkvwggk...
kssdvVvvkwwkk...
.kkkkVVvvkksk...
..kNncnnnkkdk...
..knnvvvvvnnk...
..kkkkkkkkkkk...]],
        north = [[
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
...kRrorRrorRrk.
...kRrrRrrRrRk..
...kkRrRrRrRkk..
.kkwwkkRkRkkwk..
kbbkwwvkkvwk....
kbBkvVVvVVvk....
kbBkkvVVVvk.....
kbBkNnnnnNk.....
kbbkvvvvkkk.....
.kk.knnNk.......
.....kkkk.......]],
        south = [[
................
......kk.kk.....
....kkorkrrkk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
...kRsessesRRk..
...kRsesseskRk..
..kkkdssssdkkkk.
.kwwwkddkvkwkbbk
.kwwwwwVvvkkkbck
..kkgsskVvvkkbBk
...kkssnccnkkkk.
....kkkvvvk.....
....kNNkkkkk....]],
    },
    swing_40 = {
        west = [[
................
......kk.kk.....
.....korkrokkk..
...kkrroorrrork.
...kroorrrRrrrrk
....kRrRrRrroRk.
....kRssRrkkkrrk
.....kseskksskRk
....ksseskkwwkRk
kkkkkssssdkwwwk.
kbbkkkddkvkwggk.
kbckkvVvvvkkkk..
kbBkkVVvvvvk....
kbbBkNcnnnkk....
.kkkkvvvvvvvk...
...kknnkknnkk...]],
        north = [[
................
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
...kRrorRrorRrk.
...kRrrRrrRrRk..
kkkkkRrRrRrRkk..
kbbkwkkRkRkkwwk.
kbBkvVvkkvVvkssk
kbBkkVVVVVVkkssk
kbbBkNnnnnNk.kk.
.kkkvvvkvvvvk...
...kk.kkknnk....
.......kkkkk....]],
        south = [[
......kk.kk.....
....kkorkrrkk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
kkkkRsessesRRkkk
kssksesseskkkbbk
kswkkdssssdkkbck
.kwwwkddkvkwkbBk
..kkvVvvVvkkkbBk
...kVVVVvvk.kbBk
...kNnccnNk..kk.
...kvvvkvvvk....
....knnkknnk....
....kkkk.kkk....]],
    },
    swing_60 = {
        west = [[
...kk.kk........
..korkrokkk.....
kkrroorrrork....
kroorrrRrrrrk...
.kRrRrRrroRk....
.kRssRrRrrrkkk..
..kseskRRrRkvnkk
.ksseskdRrkVvnNk
..kssssdkkvVvnNk
kkkkddkvVVvvnnNk
kssdwwkvVvvvnkk.
ksswwgkkkkkkk...
.kkkkk..........
................
...kkkkkkkkkk...
...kkkkkkkkkk...]],
        north = [[
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
...kRrorRrorRrk.
.kwkRrrRrrRrRkwk
.kwwkRrRrRrRkwwk
..kwwkRkRkRkwwk.
...kvVVvVVvvvk..
.kbkNnnnnnnNkbk.
.kBkvvvkkvvvkBk.
..kkkvvkkvvkkk..
...kNnnkknnNk...
...kNnnkknnNk...
....kkk..kkk....]],
        south = [[
.....kk..kk.....
....krokkrok....
....krrokorrk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
...kRsessesRRk..
.kkkRsesseskkkk.
kwwwkdssssdkwwwk
.kwwvkddkvkwwwk.
..kkkVVvvVVkkk..
...kkNnccnNk....
...kvvvkkvvvk...
....knnkknnk....
.....kk..kk.....]],
    },
    swing_70 = {
        north = [[
................
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRkssk
...kRrorRrorkssk
...kRrrRrrRrkwwk
kkkkkRrRrRrkwwk.
kbbkwkkRkRkwwk..
kbBkvVvkkvVvk...
kbBkkVVVVVVk....
kbbBkNnnnnNk....
.kkkvvvkvvvvk...
...kk.kkknnk....
.......kkkkk....]],
        south = [[
................
......kk.kk.....
....kkorkrrkk...
...krroorrorrk..
..kroorRrroorrk.
..krrRrrRrrRrrk.
...kRrsRrrsRrRk.
...kRsessesRRk..
...kRsesseskRk..
..kkkdssssdkkkk.
..kwwkddkvkwkbbk
...kwsskVvkkkbck
...kkssvVvvkkbBk
....kNnccnNkkkk.
.....kvvkvvk....
......kkkNnk....]],
    },
    hurt = {
        west = [[
.....kk..kk.k...
....krokkrokrk..
..kkrrorrorrrk..
..kroorRrroorrk.
.krrRrrRrrRrrrk.
.kkRrsRrrsRrRkk.
kssksessesRRkssk
kssdkesseskRdssk
.kkwkdkkkdkkwkk.
..kwwkddkvkwwk..
..kkwVvvVVkwkk..
..kkVVVVvvVkk...
.kvkNNnccnNkvk..
.kvvkvvkvvvvvk..
..kkknnk.knnkk..
....kkk...kkk...]],
    },
    down = {
        west = [[
........kkkkk...
........kcbbbk..
.......kkcbBbkk.
..kkkkkrkcbBbkvk
.krroorrkbBBkvVk
krroorRrrkkkvVVk
krorRrRrrRkvVvVk
kroRrRsRrRkVVvVk
krrRrsskrRkvVVnk
kRrRrskssRkNcnnk
kkRRdsssskkvnnNk
.kkkwdddwkvvnNkk
.kkwwkkwwkvnnkNk
..kssk.kwkkNkknk
...kk..kssk.knnk
........kk...kk.]],
    },
    minecart = {
        west = [[
kkkggkkkkkkggkkk
kggkkkokrokkkggk
kgkkroorrorrkkgk
kgkroorRrroorkgk
kgkrRrRrRrrRrkgk
kgkRssRrRrrrRkgk
kgkkseskRRrRrkgk
kgkksseskdRrkkgk
kwwwwggggggggggk
kkkkkkkkkkkkkkkk
.kNnnnnnnnnnnNk.
.kddddddddnnnnk.
..kknddddnnnkk..
.kwgknnnnnnkwgk.
.kgBkkkkkkkkgBk.
..kk........kk..]],
        north = [[
.kkggkkkkkkgkkk.
.kwkkrokrokkkgk.
.kwkrrorroorkgk.
.kwrroorRrrorgk.
.kwrrrRrrorRrgk.
.kwRrorRrorRrgk.
.kwRrrRrrRrRkgk.
.kwkRrRrRrRkkgk.
.kwwwwggggggggk.
.kkkkkkkkkkkkkk.
..knnnnnnnnnnk..
..kdddddnnnnnk..
.kwkddddddnnkwk.
.kwkddnnnnnnkwk.
.kwkkkkkkkkkkwk.
..kkkkkkkkkkkk..]],
        south = [[
.kkkgkkkkkkgkkk.
.kwkkorkrrkkkgk.
.kwkroorrorrkgk.
.kwroorRrroorgk.
.kwrRrrRrrRrrgk.
.kwRrsRrrsRrRgk.
.kwRsessesRRkgk.
.kwRsesseskRkgk.
.kwwwwggggggggk.
.kkkkkkkkkkkkkk.
..knnnnnnnnnnk..
..kdddddnnnnnk..
.kwkddddddnnkwk.
.kwkddnnnnnnkwk.
.kwkkkkkkkkkkwk.
..kkkkkkkkkkkk..]],
    },
}

return HeroPip
