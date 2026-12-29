# 0310: a sleeper's head floated over the bed

**Status:** solved 2026-12-29. In releases up to 0.4.0.

"Floating heads" (the user), of the people in the beds. It was first taken to mean that no body showed under the cover, and 0.4.0 raised the cover over
whoever lay there. That was not meant: "they weren't positioned right and they were above the beds, not that covers need bodies".

The figure hung upright before the foot of the bed, at the height where a camera at rest sees it on the pillow. The camera leans with the phone's gyro, a
controller or the mouse, and then the head slid over the bed.

Now a sleeper leans back until the head lies on the pillow in depth too (`BedPlace.lie`, `Projection:reclined`), and the raised cover is gone.
`love/render/bed_place_selftest.lua` asks that the head stays on the pillow however the camera leans.

Seen in both beds of the house where the hero wakes, at rest and leaning each way, with the Reimagined hero, and with the Voxel one leaning. The Voxel hero's hair is
deeper, so in bed little of his face shows; that is left to do.
