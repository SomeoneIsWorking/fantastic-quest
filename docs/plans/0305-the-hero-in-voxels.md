---
id: 305
title: The hero in voxels
status: done
created: 2026-12-29
---

# 0305: The hero in voxels

Asked for on 2026-12-29: a 3D hero of voxels, with vanilla's drawings from all sides as the reference. It may show what the flat side view lacks, and may
stay in the game as a look of its own beside the others (plan 0299).

- His front, back and side views are FFA's, one figure must fit all of them: hair, brown band, face, shield, sword arm, robe.
- Vanilla's pixels are the ROM's, so no drawing of theirs goes into git: what is made of them is put together while the game runs.

Built on 2026-12-29:

- `tools/build_hero_voxels.py` sculpts him in voxels of half a pixel, the project's own drawing after a look at FFA's three views, and writes
  `love/assets/hero_voxels.lua`: standing, the step, five blows, hurt, lying and in the mine cart. A pose is one body, turned to where he looks.
- `love/render/hero_voxels.lua` keeps of a pose what the camera sees, about 1000 faces, with a dark line round him. He leans back against the steep camera, or one would see
  little but his hair. For the pixels others ask of a sprite (his outline behind a wall, the portrait in the options) the same is there as pixels.
- Options, Picture, Hero: Voxel. A Moogle and a chocobo stay FFA's.
- Looked at in the game outdoors, in a room, walking, striking with the sword and in the options.

Built again on the same day, after "voxel should be voxel in the game" and "not really voxelated, it's too round": he was so fine and smooth that no voxel could be seen.
Now he is put together of boxes, 10 voxels wide and 20 tall, and each is drawn as a real cube turned the way he looks, with a light for its top, front and side and
no dark line round him.

His head is round since later that day ("Head doesn't need to be square"): its layers are discs of cubes instead of boxes, the hair and the band follow them. The one with the
box for a head stays as a look of its own, Blocky. An eye that showed on two sides of its cube made him one-eyed at an angle ("I don't like this"): now the eyes
are only on the front of his face, and in profile on its side.
