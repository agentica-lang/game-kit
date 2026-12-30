## The verdicts of `tools/check_imports.agc`, on a game `g`.

import CheckImports from "../check_imports"
import {Import, Source} from "../check_imports"

CANVAS = "pkg/micro/boards/android/canvas"
PACKAGE_CANVAS = "pkg/canvas/canvas"

# The imports of a file, and what each failure says between `path:` and its
# advice.
struct Row
  path: String
  imports: List[String] = []
  hosts: List[String] = []
  failures: List[String] = []
end

# A failure without its advice.
def short(line: String) -> String
  advices = [CheckImports.GAME_ADVICE, CheckImports.PACKAGE_ADVICE, CheckImports.UNLISTED_ADVICE]
  advices.reduce(line, ->(text, advice) { text.replace(": #{advice}", "") })
end

def test_verdicts() -> Result[Void]
  rows = [
    Row(path: "games/g/core/rules.agc", imports: ["road", "std/queue", "pkg/tilemap/tilemap"]),
    Row(path: "games/g/logic/logic.agc", imports: ["../link", "../core/rules", "pkg/game-loop/game_loop"]),
    Row(path: "games/g/main.agc", imports: [CANVAS, "pkg/micro/boards/android/store", "logic/logic", "screen/play"]),
    Row(path: "games/g/link.agc", imports: ["core/rules"], hosts: ["Link"]),
    Row(
      path: "games/g/screen/play.agc",
      imports: [CANVAS, "pkg/tilemap/tilemap", "pkg/hud/hud", "../link", "../sound/audio", "./touch"],
    ),
    Row(path: "games/g/test/rules_test.agc", imports: ["../core/rules", "../screen/play"]),
    Row(
      path: "games/g/core/rules.agc",
      imports: [CANVAS, "../screen/play", PACKAGE_CANVAS],
      failures: [
        "1: a core file may not import Canvas",
        "2: a core file may not import screen",
        "3: a core file may not import Canvas",
      ],
    ),
    # A package that draws brings the canvas with it.
    Row(path: "games/g/core/rules.agc", imports: ["pkg/hud/hud"], failures: ["1: a core file may not import drawing"]),
    Row(
      path: "games/g/logic/logic.agc",
      imports: ["pkg/tilemap/tilemap", "pkg/sprites/sprites"],
      failures: ["2: a logic file may not import drawing"],
    ),
    Row(path: "games/g/core/road.agc", hosts: ["Store"], failures: ["1: a core file may not import Store"]),
    # A file that the walk does not read is not a way around the table.
    Row(
      path: "games/g/core/road.agc",
      imports: ["../deps/x"],
      failures: ["1: a core file may not import games/g/deps/x"],
    ),
    Row(
      path: "games/g/screen/play.agc",
      imports: ["../logic/logic"],
      failures: ["1: a screen file may not import logic"],
    ),
    Row(path: "games/g/core/road.agc", imports: ["../main"], failures: ["1: a core file may not import main"]),
    Row(path: "games/g/play.agc", failures: [" of no part"]),
    Row(path: "games/g/rules/main.agc", failures: [" of no part"]),
    Row(path: "games/g.agc", failures: [" of no part"]),
    # A game in the root of its repository.
    Row(path: "core/rules.agc", imports: ["road", "../link"], failures: ["2: a core file may not import link"]),
    Row(path: "main.agc", imports: [CANVAS, "logic/logic", "fast/fast"]),
    Row(path: "test/rules_test.agc", imports: ["../core/rules"]),
    Row(
      path: "core/road.agc",
      imports: ["../fast/fast", "../game-kit/packages/a/src/a", "../packages/a/src/a", "../../x/y", "../main"],
      failures: [
        "1: a core file may not import fast/fast",
        "2: a core file may not import game-kit/packages/a/src/a",
        "3: a core file may not import packages/a/src/a",
        "4: a core file may not import ../x/y",
        "5: a core file may not import main",
      ],
    ),
    Row(path: "play.agc", failures: [" of no part"]),
    Row(path: "tests/rules_test.agc", failures: [" of no part"]),
    Row(path: "packages/a/test/a_test.agc", imports: ["../src/a"]),
    Row(
      path: "packages/sprites/src/sprites.agc",
      imports: [PACKAGE_CANVAS, "cells", "pkg/tilemap/tilemap"],
      hosts: ["Sound"],
      failures: ["3: a package file may not import packages", "1: a package file may not import Sound"],
    ),
    Row(
      path: "packages/a/src/a.agc",
      imports: ["pkg/b/b", "../../b/src/b", CANVAS, "/games/g/rules"],
      hosts: ["Sound"],
      failures: [
        "1: a package file may not import packages",
        "2: a package file may not import packages/b/src/b",
        "3: a package file may not import Canvas",
        "4: a package file may not import /games/g/rules",
        "1: a package file may not import Sound",
      ],
    ),
  ]

  for row in rows
    imports = (0...row.imports.size).map { |i| Import(spec: row.imports[i], line: i + 1) }
    hosts = row.hosts.map { |name| Import(spec: name, line: 1) }
    found = CheckImports.judge([Source(path: row.path, imports: imports, hosts: hosts)])
    try Test.eq(found.map { |line| short(line) }, row.failures.map { |said| "#{row.path}:#{said}" })
  end

  ok()
end

# What the verdicts take is what a file says.
def test_reads_a_file() -> Result[Void]
  # Where agentica keeps its own cache, out of git.
  _ = Dir.mkdir("_build")
  path = "_build/check_imports_reads.agc"
  try File.write_text(
    path,
    "# import Nope from \"nope\"\r\nimport {a, B} from \"one\"\r\nimport {\r\n  C as D,\r\n} from \"two\"\r\n" +
    "import Alias from \"pkg/x/y\"\r\n\r\nTEXT = \"import E from \\\"e\\\"\"\r\n\r\n" +
    "host module Canvas\r\n  def clear() -> Void\r\nend\r\n",
  )

  source = try CheckImports.read(path)
  try Path.remove(path)
  try Test.eq(source.imports.map { |found| "#{found.line} #{found.spec}" }, ["2 one", "3 two", "6 pkg/x/y"])
  Test.eq(source.hosts, [Import(spec: "Canvas", line: 10)])
end
