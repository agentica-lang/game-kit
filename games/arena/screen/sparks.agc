# Small balls that fly out of a hit and fall.
import {Point} from "../core/field"
import Rules from "../core/rules"
import {Figures, put} from "figures"
import {Place, Stage} from "stage"

LIFE = 0.5
GRAVITY = 9.0
STRAW = 0xFFF0C860
SPARK = 0xFFBFF8FF

struct Spark
  x: Float
  y: Float
  z: Float
  way_x: Float
  way_y: Float
  way_z: Float
  age: Float = 0.0
  tint: Int
end

def after(sparks: List[Spark], news: List[Rules.News], dt: Float) -> List[Spark]
  flying = sparks.map { |spark| moved(spark, dt) }.select { |spark| spark.age < LIFE }
  flying + news.flat_map { |one| burst(one) }
end

def draw_sparks(stage: Stage, cast: Figures, sparks: List[Spark]) -> Void
  for spark in sparks
    size = 0.22 * (1.0 - spark.age / LIFE)
    put(stage, cast.bolt, Place(x: spark.x, y: spark.y, z: spark.z, size: size, tint: spark.tint))
  end
end

private

def burst(news: Rules.News) -> List[Spark]
  case news
    Rules.News.Shot -> []
    Rules.News.Hit(at) -> ring(at, 5, 2.0, STRAW)
    Rules.News.Died(at) -> ring(at, 12, 3.2, STRAW)
    Rules.News.Spent(at) -> ring(at, 5, 1.6, SPARK)
  end
end

def ring(at: Point, count: Int, speed: Float, tint: Int) -> List[Spark]
  (0...count).map do |i|
    turn = (i.to_f * 6.283185) / count.to_f + 0.4
    up = 1.5 + (i % 3).to_f
    Spark(
      x: at.x,
      y: 0.9,
      z: at.z,
      way_x: Math.sin(turn) * speed,
      way_y: up,
      way_z: Math.cos(turn) * speed,
      tint: tint,
    )
  end
end

def moved(spark: Spark, dt: Float) -> Spark
  spark.with(
    x: spark.x + spark.way_x * dt,
    y: [spark.y + spark.way_y * dt, 0.05].max.unwrap!,
    z: spark.z + spark.way_z * dt,
    way_y: spark.way_y - GRAVITY * dt,
    age: spark.age + dt,
  )
end
