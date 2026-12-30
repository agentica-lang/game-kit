# arena on the phone

Pixels of a 2160x1080 screen at 2.625 for each dp, in landscape:

| What | Where |
|---|---|
| The power: a tap shoots, a drag aims | 1961 879 |
| The stick: anywhere in the left half | 400 700 |

Upright, on 1080x2160, the power is at 881 1959.

With a game controller, the first one that is connected:

| Control | What it does |
|---|---|
| Left stick, or the arrows | Walks |
| Right stick | Aims |
| Right trigger, right shoulder or south (A of an Xbox one) | Shoots: along the aim, or at the nearest with the right stick at rest |

The upper left corner has the frames a second, the work of a frame and the longest
one of the last second. The log has the same line, once a second.

## Speed

A middle phone of 2018 (Snapdragon 630, 1080x2160), agentica-micro `860d5f7` (Vulkan). The work is from the events to
`present`, without it.

| Scene | Meshes drawn | Frames a second | Work of a frame |
|---|---|---|---|
| The robot alone, walking | 22 | 60 | 0.7 to 1.5 ms |
| A match: 5 dummies, shots, the aim | 37 to 70 | 60 | 1.5 to 3.4 ms |
| 50 dummies in view (a copy) | 172 to 200 | 60 | 6 to 11 ms |

The 13 meshes load in 36 ms. Seconds under 58 frames are those of a screenshot or of a
turn of the screen.
