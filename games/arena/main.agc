import {Store} from "pkg/micro/boards/android/store"
import Figures from "screen/figures"
import {Part} from "screen/models"
import Pad from "screen/pad"
import Play from "screen/play"
import {Eye, Place, Stage} from "screen/stage"
import Audio from "sound/audio"

# A copy of what the game uses of `boards/android/scene.agc` of agentica-micro.
host module Scene
  resource Mesh


  def available() -> Bool
  def mesh(data: Bytes) -> Mesh
  def camera(x: Float, y: Float, z: Float, at_x: Float, at_y: Float, at_z: Float, degrees: Float) -> Void
  def light(x: Float, y: Float, z: Float, sun: Int, ambient: Int) -> Void
  def draw(
    mesh: Mesh,
    x: Float,
    y: Float,
    z: Float,
    yaw: Float,
    pitch: Float,
    roll: Float,
    size: Float,
    tint: Int,
  ) -> Int
  def part(
    parent: Int,
    mesh: Mesh,
    x: Float,
    y: Float,
    z: Float,
    yaw: Float,
    pitch: Float,
    roll: Float,
    size: Float,
    tint: Int,
  ) -> Int
end

# A copy of `boards/android/gamepad.agc` of agentica-micro, newer than the tag of
# `micro`: with the next tag, the import from `pkg/micro/boards/android/gamepad`
# takes its place.
host module Gamepad
  def connected(pad: Int) -> Bool
  def buttons(pad: Int) -> Int
  def axis(pad: Int, axis: Int) -> Float
end

def main() -> Void
  start = Time.monotonic_ms()
  meshes = Figures.parts().map { |part| load(part) }
  puts("#{meshes.size} meshes in #{Time.monotonic_ms() - start} ms")
  Scene.light(-0.6, -1.6, -1.0, 0xFFB4B0A0, 0xFF6A6E80)
  Play.run(stage(meshes), Audio.load(), &reading)
end

# The assets come with the app: one that is not there is a fault of the build.
def load(part: Part) -> Scene.Mesh = Scene.mesh(Store.asset(part.file).unwrap!.slice(part.from, part.size))

def stage(meshes: List[Scene.Mesh]) -> Stage
  Stage(
    ready: -> { Scene.available() },
    camera: ->(eye) { Scene.camera(eye.x, eye.y, eye.z, eye.at_x, eye.at_y, eye.at_z, eye.degrees) },
    draw: ->(mesh, at) { Scene.draw(meshes[mesh], at.x, at.y, at.z, at.yaw, at.pitch, at.roll, at.size, at.tint) },
    part: ->(parent, mesh, at) {
      Scene.part(parent, meshes[mesh], at.x, at.y, at.z, at.yaw, at.pitch, at.roll, at.size, at.tint)
    },
  )
end

# The first controller. It reads its buttons once, as that forgets the short presses.
def reading() -> Pad.Reading
  Pad.Reading(
    connected: Gamepad.connected(0),
    buttons: Gamepad.buttons(0),
    left_x: Gamepad.axis(0, 0),
    left_y: Gamepad.axis(0, 1),
    right_x: Gamepad.axis(0, 2),
    right_y: Gamepad.axis(0, 3),
  )
end
