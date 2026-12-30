import {Sound} from "pkg/micro/boards/android/sound"
import Rules from "../core/rules"

struct Audio
  shot: Sound.Clip
  hit: Sound.Clip
  death: Sound.Clip
end

def load() -> Audio = Audio(shot: Sound.load("shot.wav"), hit: Sound.load("hit.wav"), death: Sound.load("death.wav"))

# `rate` changes the pitch a little each time.
def play(audio: Audio, news: List[Rules.News], rate: Float) -> Void
  for one in news
    _ = case one
      Rules.News.Shot -> Sound.play(audio.shot, 0.6, rate)
      Rules.News.Hit(_) -> Sound.play(audio.hit, 0.8, rate)
      Rules.News.Died(_) -> Sound.play(audio.death, 0.9, rate)
      Rules.News.Spent(_) -> Sound.play(audio.hit, 0.3, rate * 1.4)
    end
  end
end
