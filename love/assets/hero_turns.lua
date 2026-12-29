-- The hero between two of his four ways, in FFA's three inks (`+` light, `o` middle, `#` dark): how he stands, and with the sword arm out as he spins.
-- The project's own drawing after FFA's; the eastern ones are these turned over.
local HeroTurns = {}

HeroTurns.stand = {
    southwest = [[
.....######.....
...##########...
...###########..
...#+###o#####..
..##+##+#######.
...#oo#oo#####..
...###+#+####...
...#+#++#++##...
.###+++++####...
#oo##+++#oo+##..
#+#o####oo#++#..
#+##ooo##o#+o#..
#+o#ooo###+#o#..
.##.####oo####..
....#oo##oo#....
....########....]],
    northwest = [[
.....######.....
...########o##..
..########o#o#..
..############..
..#############.
...############.
...+##########..
..#++########...
.###+####+###...
#oo##+++##oo##..
#+o#oooo#o#+o#..
#+#oooooo##++#..
.#o#oooo###+#...
.##oo##ooo###...
...##.#ooo#.....
......#####.....]],
}

HeroTurns.spin = {
    southwest = [[
.....######.....
...##########...
...###########..
...#+###o#####..
..##+##+#######.
...#oo#oo#####..
...###+#+####...
...#+#++#++##...
..##+++++####...
.###o+++#oo+##..
#++oo###oo#++#..
#++o#ooo#o#+o#..
.###ooo###+#o#..
...#####oo####..
...#oo###ooo#...
...##########...]],
    northwest = [[
.....######.....
...########o##..
..########o#o#..
..############..
..#############.
...############.
...+##########..
..#++########...
.####+###+###...
#++oo+++##oo##..
#++ooooo#o#+o#..
.###ooooo##++#..
...#oooo###+#...
..#ooo##ooo##...
..####.#ooo#....
.......#####....]],
}

-- Pip's, in his own inks (love/assets/hero_pip.lua).
HeroTurns.pip = {
    southwest = [[
......kk.kk.....
....kkorkrokk...
...krroorrrork..
..kroorRrrroork.
..krrRrrRrrrRrk.
..kRrsRrrsRrrRk.
..kRsessesRRrRk.
..kkseskseRkRk..
..kkssssddkkkkk.
.kwwwkdkvkwwwk..
kwggkVvvVkwggwk.
ksskVVVVvkkwwk..
kssdNnccnNkkssk.
.kkkvvvkvvvkssk.
...knnkkknnkkk..
...kkkkkkkkkk...]],
    northwest = [[
......kk.kk.....
....kkrokrokk...
...krrorroorrk..
..krroorRrrorrk.
..krrrRrrorRrrk.
..kRrorRrorRrk..
..kRrrRrrRrrRk..
..ksRrRrRrRRkk..
.kkskkRkRkRkkkk.
kbbkwwvkkkvwwsk.
kbBkgvVVvVvgkkk.
kbBkVVvVVvvkssk.
kbkNnnnnnnkkssk.
.kkkvvvvkvvkkk..
....knnkkknnk...
....kkkkkkkkk...]],
}

return HeroTurns
