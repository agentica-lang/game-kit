# How the robot moves its parts. The foot on the ground goes back as fast as the
# robot goes on, so it does not slide.
import Models from "models"
import {Place} from "stage"

# How large the robot is drawn. What follows is in the units of its model.
SIZE = 1.35
# From the hip to the sole.
LEG = 0.36
# How far a foot goes to the front and to the back of the hip.
REACH = 0.21
# A foot comes back in the air as high as this.
LIFT = 0.07
ARMS = 0.8
# In degrees: the body of one that walks, and the arm at a shot.
LEAN = 6.0
KICK = 25.0

# `aim` is 0.0 for an arm that hangs, and more for one that points: 1.0 at the
# moment of a shot, which throws it up.
def pose(walked: Float, moving: Bool, aim: Float) -> List[Place]
  pose = Models.ROBOT.map { |_| Place() }
  lean = 0.0
  if moving
    far = walked / SIZE
    left = foot(far)
    right = foot(far + REACH * 2.0)
    # The leg on the ground is stiff: the body goes up and down on it.
    low = LEG - Math.sqrt(LEG * LEG - left.z * left.z)
    lean = LEAN
    pose = pose.set(Models.ROBOT_BODY, Place(y: -low, pitch: lean))
      .set(Models.ROBOT_LEG_LEFT, Place(y: left.y, pitch: turn(left.z) - lean))
      .set(Models.ROBOT_LEG_RIGHT, Place(y: right.y, pitch: turn(right.z) - lean))
      .set(Models.ROBOT_ARM_LEFT, Place(pitch: turn(right.z) * ARMS))
      .set(Models.ROBOT_ARM_RIGHT, Place(pitch: turn(left.z) * ARMS))
  end

  return pose if aim <= 0.0
  pose.set(Models.ROBOT_ARM_RIGHT, Place(pitch: -90.0 - lean - KICK * aim))
end

# Where a foot is from its hip: `z` to the front, and `y` over the ground. It is
# on the ground in the first half of its way.
def foot(walked: Float) -> Place
  part = walked / (REACH * 4.0)
  part = part - part.floor().to_f
  return Place(z: REACH * (1.0 - part * 4.0)) if part < 0.5

  Place(z: REACH * (part * 4.0 - 3.0), y: LIFT * Math.sin((part - 0.5) * 6.283185))
end

private

# The pitch of a leg with its foot there. A turn of more than 0.0 goes to the back.
def turn(z: Float) -> Float
  s = z / LEG
  -57.29578 * (s + (s * s * s) / 6.0 + s * s * s * s * s * 0.075)
end
