# The whole game, with no screen and no clock.
import Collision from "pkg/collision-2d/collision"
import Field from "field"
import {Point} from "field"

SPEED = 3.4
# The robot is a circle for what stops it.
ROBOT_RADIUS = 0.42
# How fast it turns to where it goes, in degrees a second.
TURN = 900.0

# The power: how far it goes, how fast, and how thick it is.
RANGE = 7.5
BOLT_SPEED = 13.0
BOLT_RADIUS = 0.18
# The seconds until the next one, and those that the robot looks where it shot.
RELOAD = 0.8
AIMED = 0.35

LIFE = 4
DUMMY_RADIUS = 0.45
# The seconds that a dead dummy takes to be back.
RETURN = 3.0
# In the last ones it comes up. It waits for that until its place is free.
RISE = 0.25
# Where they stand, one of them behind a wall of crates.
STANDS = [
  Point(x: -5.5, z: -3.8),
  Point(x: -3.2, z: 3.2),
  Point(x: 3.2, z: -2.4),
  Point(x: 6.4, z: 5.0),
  Point(x: 10.2, z: -0.6),
]

struct Robot
  at: Point
  yaw: Float = 0.0
  # How far it has walked: its legs follow it.
  walked: Float = 0.0
  moving: Bool = false
  # The seconds left until it can shoot, and of looking where it shot.
  reload: Float = 0.0
  aimed: Float = 0.0
end

struct Dummy
  at: Point
  life: Int = LIFE
  # The seconds since the last hit, and the way of that shot.
  hit: Float = 100.0
  way: Point
  # The seconds left until it is back, or 0.0 for one that stands.
  down: Float = 0.0
end

struct Bolt
  at: Point
  # With a length of 1.
  way: Point
  gone: Float = 0.0
  # Where it ends if it hits nobody.
  reach: Float
end

# What has just happened, for the effects and the sounds.
enum News
  Shot
  Hit(Point)
  Died(Point)
  # A shot that ended on a crate, on the wall or in the air.
  Spent(Point)
end

struct World
  robot: Robot
  dummies: List[Dummy]
  bolts: List[Bolt] = []
  news: List[News] = []
end

def new_world() -> World = World(robot: Robot(at: Point(x: 0.0, z: 0.5)), dummies: STANDS.map { |at| new_dummy(at) })

# `stick` is where the robot goes, with a length of 1.0 at most. The news are those
# of this step.
def step(world: World, stick: Point, dt: Float) -> World
  dummies = world.dummies.map { |dummy| rested(dummy, world.robot, dt) }
  standing = dummies.select { |dummy| stands?(dummy) }.map { |dummy| dummy.at }
  robot = walk(world.robot, stick, standing, dt)
  robot = robot.with(reload: [robot.reload - dt, 0.0].max.unwrap!, aimed: [robot.aimed - dt, 0.0].max.unwrap!)
  fly(world.with(robot: robot, dummies: dummies, bolts: [], news: []), world.bolts, dt)
end

# Shoots that way, or at the nearest dummy in range when there is none. Before the
# robot is ready it changes nothing. It comes after `step`, which drops the news.
def shoot(world: World, way: Optional[Point]) -> World
  robot = world.robot
  return world if robot.reload > 0.0

  aim = Field.unit(way.unwrap_or(nearest(world))).unwrap_or(Point(x: 0.0, z: 1.0))
  bolt = Bolt(at: robot.at, way: aim, reach: reach(robot.at, aim))
  world.with(
    robot: robot.with(yaw: Field.degrees(aim), reload: RELOAD, aimed: AIMED),
    bolts: world.bolts.push(bolt),
    news: world.news.push(News.Shot),
  )
end

# How far a shot goes that way with nobody there: to a crate, to the wall or to its
# range. `way` has a length of 1.
def reach(from: Point, way: Point) -> Float
  side = 1.0 + BOLT_RADIUS * 2.0
  best = [
    RANGE,
    to_wall(from.x, way.x, Field.WIDE / 2.0 - BOLT_RADIUS),
    to_wall(from.z, way.z, Field.DEEP / 2.0 - BOLT_RADIUS),
  ].min.unwrap!

  for crate in Field.CRATES
    box = Collision.Box(x: crate.x - side / 2.0, y: crate.z - side / 2.0, w: side, h: side)
    best = [best, Collision.ray_box(from.x, from.z, way.x, way.z, box).unwrap_or(best)].min.unwrap!
  end

  best
end

def stands?(dummy: Dummy) -> Bool = dummy.down <= 0.0

private

def walk(robot: Robot, stick: Point, dummies: List[Point], dt: Float) -> Robot
  return robot.with(moving: false) if Field.length(stick) < 0.01

  at = Field.settled(Field.plus(robot.at, stick, SPEED * dt), ROBOT_RADIUS, dummies, DUMMY_RADIUS)
  yaw = robot.yaw
  if robot.aimed <= 0.0
    yaw = Field.turned(yaw, Field.degrees(stick), TURN * dt)
  end

  robot.with(at: at, yaw: yaw, walked: robot.walked + Field.far(robot.at, at), moving: true)
end

def rested(dummy: Dummy, robot: Robot, dt: Float) -> Dummy
  dummy = dummy.with(hit: dummy.hit + dt)
  return dummy if stands?(dummy)

  down = dummy.down - dt
  if Field.far(dummy.at, robot.at) < ROBOT_RADIUS + DUMMY_RADIUS
    down = [down, RISE].max.unwrap!
  end

  return dummy.with(down: down) if down > 0.0
  new_dummy(dummy.at)
end

def new_dummy(at: Point) -> Dummy = Dummy(at: at, way: Point(x: 0.0, z: 1.0))

# The way to the nearest dummy in range that a shot gets to, or else to the nearest
# one, or else the one that the robot looks.
def nearest(world: World) -> Point
  from = world.robot.at
  turn = world.robot.yaw / 57.29577951
  best = Point(x: Math.sin(turn), z: Math.cos(turn))
  most = RANGE + DUMMY_RADIUS
  free = false
  for dummy in world.dummies
    way = Field.plus(dummy.at, from, -1.0)
    far = Field.length(way)
    next if not stands?(dummy) or far > RANGE + DUMMY_RADIUS or far < 0.0001

    clear = reach(from, Point(x: way.x / far, z: way.z / far)) > far - DUMMY_RADIUS - BOLT_RADIUS
    if (clear and not free) or (clear == free and far < most)
      most = far
      best = way
      free = clear
    end
  end

  best
end

def to_wall(from: Float, way: Float, wall: Float) -> Float
  return RANGE if way.abs < 0.0001
  return (wall - from) / way if way > 0.0
  (-wall - from) / way
end

def fly(world: World, bolts: List[Bolt], dt: Float) -> World
  for bolt in bolts
    gone = [bolt.gone + BOLT_SPEED * dt, bolt.reach].min.unwrap!
    at = Field.plus(bolt.at, bolt.way, gone - bolt.gone)
    case struck(world.dummies, bolt.at, at)
      some(i) -> world = hurt(world, i, bolt.way)
      none ->
        if gone >= bolt.reach
          world = world.with(news: world.news.push(News.Spent(at)))
        else
          world = world.with(bolts: world.bolts.push(bolt.with(at: at, gone: gone)))
        end
    end
  end

  world
end

# The dummy that a shot finds first from one place to another.
def struck(dummies: List[Dummy], from: Point, to: Point) -> Optional[Int]
  found: Optional[Int] = none
  least = 1000.0
  for i in 0...dummies.size
    at = dummies[i].at
    circle = Collision.circle_at(at.x, at.z, DUMMY_RADIUS + BOLT_RADIUS)
    far = Field.far(from, at)
    if stands?(dummies[i]) and far < least and Collision.segment_circle?(from.x, from.z, to.x, to.z, circle)
      found = some(i)
      least = far
    end
  end

  found
end

def hurt(world: World, i: Int, way: Point) -> World
  dummy = world.dummies[i]
  dummy = dummy.with(life: dummy.life - 1, hit: 0.0, way: way)
  news = News.Hit(dummy.at)
  if dummy.life <= 0
    dummy = dummy.with(down: RETURN)
    news = News.Died(dummy.at)
  end

  world.with(dummies: world.dummies.set(i, dummy), news: world.news.push(news))
end
