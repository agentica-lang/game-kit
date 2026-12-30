# The arena on the ground: x goes right and z comes to the camera, from its middle.

# The floor of art/models.py has this size.
WIDE = 24.0
DEEP = 14.0
# The middle of each crate, which takes a square of 1.
CRATES = [
  Point(x: -6.5, z: -2.5),
  Point(x: -5.5, z: -2.5),
  Point(x: -4.5, z: -2.5),
  Point(x: 4.5, z: 2.5),
  Point(x: 5.5, z: 2.5),
  Point(x: 6.5, z: 2.5),
  Point(x: -0.5, z: -3.5),
  Point(x: -0.5, z: -4.5),
  Point(x: 0.5, z: 3.5),
  Point(x: 0.5, z: 4.5),
  Point(x: -8.5, z: 2.5),
  Point(x: -8.5, z: 3.5),
  Point(x: 8.5, z: -3.5),
  Point(x: 8.5, z: -2.5),
]

# A place, or a way with the length of its strength.
struct Point
  x: Float
  z: Float
end

def plus(a: Point, b: Point, times: Float = 1.0) -> Point = Point(x: a.x + b.x * times, z: a.z + b.z * times)

def length(way: Point) -> Float = Math.sqrt(way.x * way.x + way.z * way.z)

def far(a: Point, b: Point) -> Float = length(plus(b, a, -1.0))

# The way with a length of 1, or none when it goes nowhere.
def unit(way: Point) -> Optional[Point]
  long = length(way)
  return none if long < 0.0001
  some(Point(x: way.x / long, z: way.z / long))
end

# The turn of what looks this way: 0.0 looks to the camera, and 90.0 right.
def degrees(way: Point) -> Float
  # Agentica has no arc tangent: this one is right to 0.001 degrees.
  low = [way.x.abs, way.z.abs].min.unwrap!
  high = [way.x.abs, way.z.abs].max.unwrap!
  return 0.0 if high < 0.0001
  t = low / high
  s = t * t
  angle = (
    t *
    (0.99997726 + s * (-0.33262347 + s * (0.19354346 + s * (-0.11643287 + s * (0.05265332 - s * 0.0117212)))))
  )

  angle = angle * 57.29577951
  if way.x.abs > way.z.abs
    angle = 90.0 - angle
  end

  if way.z < 0.0
    angle = 180.0 - angle
  end

  return -angle if way.x < 0.0
  angle
end

# What goes from one turn to another by the short side, `most` degrees at most.
def turned(from: Float, to: Float, most: Float) -> Float
  gap = to - from
  while gap > 180.0
    gap = gap - 360.0
  end

  while gap < -180.0
    gap = gap + 360.0
  end

  from + gap.clamp(-most, most)
end

# Where a round thing ends when it is put at a place: out of the crates, of the
# other round things and of the wall. It slides along what stops it.
def settled(at: Point, radius: Float, others: List[Point], other_radius: Float) -> Point
  for crate in CRATES
    near = Point(x: at.x.clamp(crate.x - 0.5, crate.x + 0.5), z: at.z.clamp(crate.z - 0.5, crate.z + 0.5))
    at = pushed(at, near, radius)
  end

  for other in others
    at = pushed(at, other, radius + other_radius)
  end

  wide = WIDE / 2.0 - radius
  deep = DEEP / 2.0 - radius
  Point(x: at.x.clamp(-wide, wide), z: at.z.clamp(-deep, deep))
end

private

def pushed(at: Point, from: Point, radius: Float) -> Point
  way = plus(at, from, -1.0)
  long = length(way)
  return at if long >= radius or long < 0.0001
  plus(from, way, radius / long)
end
