# Frames a second and the work of a frame, which answer if 3D is fluid here.
import {Canvas} from "pkg/micro/boards/android/canvas"

WINDOW_NS = 1000000000

struct Meter
  since: Int
  frames: Int = 0
  work: Int = 0
  longest: Int = 0
  text: String = ""
end

# After the work of a frame, from `start` to `now`. It logs each second.
def measured(meter: Meter, start: Int, now: Int) -> Meter
  work = now - start
  frames = meter.frames + 1
  all = meter.work + work
  longest = [meter.longest, work].max.unwrap!
  past = now - meter.since
  return meter.with(frames: frames, work: all, longest: longest) if past < WINDOW_NS

  rate = ((frames.to_f * 1000000000.0) / past.to_f).round()
  text = "#{rate} fps  #{tenths(all / frames)} ms  max #{tenths(longest)}"
  puts(text)
  Meter(since: now, text: text)
end

def draw(meter: Meter) -> Void
  Canvas.text(16.0, 24.0, 12.0, 0.0, 0xA0FFFFFF, meter.text)
end

private

def tenths(ns: Int) -> Float = (ns / 100000).to_f / 10.0
