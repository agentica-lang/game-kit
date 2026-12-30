import Opening from "../src/opening"

# The time of a frame and of a step, in ms.
FRAME = 100
STEP = 90
AFTER = 0xFF123456

# What a run did, in order.
struct Seen
  steps: List[Int]
  ended: Int
  calls: List[String]
  # When each step started, and the last fill: its color and when.
  starts: List[Int]
  fill: Int
  filled: Int
  # If a touch is left for the first screen.
  left: Bool
end

# With no letters, as a test has a budget of steps, and a clock that only frames, waits and steps move, and a touch at
# each time of `touches`.
def seen(sound: Bool, count: Int, touches: List[Int] = [], frame: Int = FRAME) -> Seen
  clock: Channel[Int] = Channel.new(1)
  calls: Channel[String] = Channel.new(10000)
  starts: Channel[Int] = Channel.new(100)
  fills: Channel[List[Int]] = Channel.new(1)
  waiting: Channel[List[Int]] = Channel.new(1)
  _ = waiting.send(touches, 0)
  _ = clock.send(0, 0)
  now = -> {
    at = clock.recv(0).unwrap!
    _ = clock.send(at, 0)
    at
  }

  pass = ->(ms: Int) {
    _ = clock.send(clock.recv(0).unwrap! + ms, 0)
    nil
  }

  screen = Opening.Screen(
    width: -> { 823.0 },
    height: -> { 411.0 },
    fill: ->(color) {
      _ = fills.recv(0)
      _ = fills.send([color, now.call()], 0)
      nil
    },
    line: ->(_, _, _, _, _, _) { nil },
    circle: ->(_, _, _, _) { nil },
    present: -> { pass.call(frame) },
    touched: -> {
      all = waiting.recv(0).unwrap!
      later = all.filter(->(at) { at > now.call() })
      _ = waiting.send(later, 0)
      later.size < all.size
    },
    wait: ->(ms) { pass.call(ms) },
    now: now,
    play: -> {
      _ = calls.send("play", 0)
      nil
    },
    stop: -> {
      _ = calls.send("stop", 0)
      nil
    },
  )

  steps = (0...count).to_a.map do |i|
    ->(done: List[Int]) {
      _ = starts.send(now.call(), 0)
      pass.call(STEP)
      done.push(i)
    }
  end

  start: List[Int] = []
  done = Opening.run(screen, sound, AFTER, start, steps, name: "")
  heard: List[String] = []
  while not calls.empty?()
    heard = heard.push(calls.recv(0).unwrap!)
  end

  began: List[Int] = []
  while not starts.empty?()
    began = began.push(starts.recv(0).unwrap!)
  end

  last = fills.recv(0).unwrap!
  Seen(
    steps: done,
    ended: now.call(),
    calls: heard,
    starts: began,
    fill: last[0],
    filled: last[1],
    left: screen.touched.call(),
  )
end

def test_it_ends_on_time_with_every_step_done_once() -> Result[Void]
  # The first step is before the spark, and the ones that fit are in the time of the name.
  for count in [0, 1, 4]
    one = seen(true, count)
    before = FRAME + [count, 1].min.unwrap! * STEP
    try Test.eq(one.steps, (0...count).to_a)
    try Test.assert(
      one.ended >= before + 2500 and one.ended <= before + 2500 + FRAME * 2,
      "#{count} steps: #{one.ended}",
    )

    try Test.eq(one.calls, ["play", "stop"])
  end

  ok()
end

def test_a_slow_screen_and_many_steps_lose_none() -> Result[Void]
  slow = seen(true, 3, frame: 200)
  try Test.eq(slow.steps, [0, 1, 2])
  try Test.assert(slow.ended <= 200 + STEP + 2500 + 400, "it ended at #{slow.ended}")
  many = seen(true, 20)
  try Test.eq(many.steps, (0...20).to_a)
  # None starts from a tenth of a second before the picture leaves until the screen is all of `after`.
  leaves = FRAME + STEP + 2330
  held = many.starts.filter(->(at) { at > leaves - 100 and at < many.filled })
  try Test.eq(held, [])
  try Test.assert(many.starts.last > many.filled, "no step is left for after the picture")
  Test.eq(many.fill, AFTER)
end

def test_a_touch_ends_it_at_any_time_with_every_step_done_once() -> Result[Void]
  for touch in [0, 200, 1000, 1400, 2100, 2500]
    one = seen(true, 4, touches: [touch])
    try Test.eq(one.steps, [0, 1, 2, 3])
    try Test.assert(one.ended <= [touch, FRAME + STEP].max.unwrap! + STEP * 4, "touch at #{touch}: #{one.ended}")
    try Test.eq(one.calls, ["play", "stop"])
  end

  ok()
end

def test_a_second_touch_while_the_steps_load_is_not_for_the_first_screen() -> Result[Void]
  one = seen(true, 4, touches: [1000, 1250])
  try Test.assert(one.ended > 1250, "the steps ended at #{one.ended}, before the second touch")
  Test.eq(one.left, false)
end

def test_it_is_silent_when_the_player_wants_no_sound() -> Result[Void] = Test.eq(seen(false, 2).calls, [])
