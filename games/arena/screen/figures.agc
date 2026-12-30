# The meshes of the game in one list, and how a figure of several parts is drawn.
import Models from "models"
import {Place, Stage} from "stage"

struct Figure
  # The place of its first part in the list.
  first: Int
  parts: List[Models.Part]
end

struct Figures
  robot: Figure
  floor: Figure
  crate: Figure
  disc: Figure
  dash: Figure
  bolt: Figure
  dummy: Figure
end

def all() -> Figures
  Figures(
    robot: Figure(first: 0, parts: Models.ROBOT),
    floor: Figure(first: 6, parts: Models.FLOOR),
    crate: Figure(first: 7, parts: Models.CRATE),
    disc: Figure(first: 8, parts: Models.DISC),
    dash: Figure(first: 9, parts: Models.DASH),
    bolt: Figure(first: 10, parts: Models.BOLT),
    dummy: Figure(first: 11, parts: Models.DUMMY),
  )
end

# The parts of all, in the order of `first`.
def parts() -> List[Models.Part]
  Models.ROBOT + Models.FLOOR + Models.CRATE + Models.DISC + Models.DASH + Models.BOLT + Models.DUMMY
end

# Draws the figure at a place, with its first joint over it. `pose` has the turns of each part on its joint, and
# how far it goes from there.
def draw(stage: Stage, figure: Figure, at: Place, pose: List[Place]) -> Void
  numbers: List[Int] = []
  for i in 0...figure.parts.size
    part = figure.parts[i]
    turn = pose[i]
    if part.parent < 0
      root = at.with(y: at.y + (part.y + turn.y) * at.size, pitch: turn.pitch)
      numbers = numbers.push(stage.draw.call(figure.first, root))
    else
      place = turn.with(x: part.x + turn.x, y: part.y + turn.y, z: part.z + turn.z, tint: at.tint)
      numbers = numbers.push(stage.part.call(numbers[part.parent], figure.first + i, place))
    end
  end
end

# A figure of one part.
def put(stage: Stage, figure: Figure, at: Place) -> Void
  _ = stage.draw.call(figure.first, at)
end
