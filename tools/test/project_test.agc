## The recipes of `kit.just` in the repository of a game, which has this one in its
## folder `game-kit`, as README.md says: with the game in the root, or in `games/g`.

# The files of a project.
FILES = {
  "justfile": "kit := \"game-kit\"\n\nimport \"kit.just\"\n\ndefault:\n    @just --list\n",
  ".gitignore": "/build/\n_build/\ndeps/\n",
  "agentica.toml": "name = \"project\"\nagentica = \"0.50.1\"\n",
  # It shows the script that it is asked to run.
  "blender": "#!/bin/sh\nwhile [ \"$1\" != -P ]; do shift; done\nhead -n 1 \"$2\"\nexit 1\n",
}

# Those of its game.
GAME_FILES = {
  "main.agc": "import {double} from \"core/rules\"\n\ndef main() -> Void\n  puts(double(2))\nend\n",
  "simulate.agc": "def main() -> Void\n  System.args().each { |word| puts(word) }\nend\n",
  "core/rules.agc": "def double(n: Int) -> Int = n * 2\n",
  "test/rules_test.agc": (
    "import {double} from \"../core/rules\"\n\ndef test_double() -> Result[Void] = Test.eq(double(2), 4)\n"
  ),
  "art/models.py": "",
}

ONE = Layout(home: "_build/a game", place: "", words: [], name: "game")

MANY = Layout(home: "_build/a project", place: "games/g/", words: ["g"], name: "g")

# A folder with its own agentica.toml is not of the game: no check reads it.
OTHER = "def  main( ) -> Void\n"

# The settings of an app that says nothing but its id.
DEFAULTS = (
  "MICRO_APP_ORIENTATION=any\nMICRO_APP_VERSION=\nMICRO_APP_VERSION_CODE=1\nMICRO_APP_INTERNET=yes\n" +
  "MICRO_APP_CATEGORY=game\n"
)

# The lines of the file of the app, and what is said of them.
REFUSED = {
  "colour=red": "games/g/app takes id, name",
  "code=1\ncode=2": "games/g/app has code twice",
  "id=com.example.test": "cannot end in .test",
}

struct Ran
  status: Int
  said: String
end

# `home` has a space, as the path of any project may have. `place` is the folder of
# the game in it, `words` what names the game in a recipe, and `name` what is built.
struct Layout
  home: String
  place: String
  words: List[String]
  name: String
end

def test_a_game_in_the_root() -> Result[Void]
  try project(ONE)
  for folder in ["fast", "tests", "games/g"]
    _ = Dir.mkdir("#{ONE.home}/#{folder}")
  end

  try File.write_text("#{ONE.home}/fast/play.agc", OTHER)
  try File.write_text("#{ONE.home}/fast/agentica.toml", "name = \"fast\"\n")
  _ = try run("git", ["init", "-q"], ONE.home)
  try plays(ONE)

  named = try just(ONE, ["build", "g"])
  try Test.assert(named.status != 0 and named.said.include?("not contain recipe `g`"), named.said)
  for path in ["loose.agc", "tests/rules_test.agc"]
    try File.write_text("#{ONE.home}/#{path}", "def a() -> Int = 1\n")

    refused = try just(ONE, ["imports"])
    try Path.remove("#{ONE.home}/#{path}")
    try Test.assert(refused.status == 1 and refused.said.include?("#{path}: of no part"), refused.said)
  end

  second = "#{ONE.home}/games/g/main.agc"
  try File.write_text(second, "")

  both = try just(ONE, ["size"])
  try Path.remove(second)
  Test.assert(both.status != 0 and both.said.include?("here and in games/"), both.said)
end

def test_a_game_of_many() -> Result[Void]
  try project(MANY)
  try plays(MANY)

  none_named = try just(MANY, ["build"])
  Test.assert(none_named.status != 0 and none_named.said.include?("`_build` got 0 arguments"), none_named.said)
end

def test_what_a_game_says_of_its_app() -> Result[Void]
  try project(ONE)
  try project(MANY)
  _ = Path.remove("#{ONE.home}/app")

  bare = try just(ONE, ["_app", "game"])
  try Test.assert(bare.status == 2 and bare.said.include?("app needs the id of the game"), bare.said)
  try File.write_text("#{ONE.home}/app", "id=com.example.one")

  one = try just(ONE, ["_app", "game"])
  try Test.eq(one.said, "MICRO_APP_ID=com.example.one\nMICRO_APP_LABEL=Game\n#{DEFAULTS}")

  app_file = "#{MANY.home}/games/g/app"
  old_name = "#{MANY.home}/games/g/name"
  _ = Path.remove(app_file)
  _ = Path.remove(old_name)

  plain = try just(MANY, ["_app", "g"])
  try Test.eq(plain.said, "MICRO_APP_ID=com.agenticalang.games.g\nMICRO_APP_LABEL=G\n#{DEFAULTS}")

  kind = try just(MANY, ["_app", "g", "beta"])
  try Test.assert(kind.status == 2 and kind.said.include?("KIND is test or nothing, not beta"), kind.said)

  try File.write_text(old_name, "Game")

  old = try just(MANY, ["_app", "g"])
  try Path.remove(old_name)
  try Test.assert(old.status == 2 and old.said.include?("games/g/name is not read"), old.said)
  try File.write_text(app_file, "id=com.example.g\r\nname=The = G\r\norientation=landscape")

  app = try just(MANY, ["_app", "g", "test"])
  try Test.assert(app.said.include?("ID=com.example.g.test\nMICRO_APP_LABEL=The = G test\n"), app.said)
  try Test.assert(app.said.include?("ORIENTATION=landscape\n"), app.said)

  for lines in REFUSED.keys
    try File.write_text(app_file, lines)

    refused = try just(MANY, ["_app", "g"])
    try Test.assert(refused.status == 2 and refused.said.include?(REFUSED[lines]), "#{lines}: #{refused.said}")
  end

  Path.remove(app_file)
end

private

# What is the same for a game in any place.
def plays(layout: Layout) -> Result[Void]
  bare = try just(layout, [])
  try Test.assert(bare.status == 0 and bare.said.include?("verify"), bare.said)

  verified = try just(layout, ["verify"])
  try Test.assert(verified.status == 0, verified.said)
  # Of the game, and nothing of the kit.
  try Test.assert(verified.said.include?("check_imports: ok, 4 files"), verified.said)
  try Test.assert(verified.said.include?("check_file_size: ok, 4 files"), verified.said)
  try Test.assert(verified.said.include?("1 passed"), verified.said)

  built = try just(layout, ["build"] + layout.words)
  try Test.assert(built.status == 0, built.said)
  try Test.assert(File.stat("#{layout.home}/build/#{layout.name}/main.agcb").ok?, built.said)

  played = try just(layout, ["simulate"] + layout.words + ["3", "1", "general hard"])
  try Test.assert(played.said.include?("3\n1\ngeneral\nhard\n"), played.said)

  listed = try just(layout, ["model", "list"] + layout.words)
  try Test.assert(listed.said.include?("What `just model` does inside Blender"), listed.said)

  rules = "#{layout.place}core/rules.agc"
  try File.write_text("#{layout.home}/#{rules}", "import Main from \"../main\"\n\ndef a() -> Int = 1\n")

  refused = try just(layout, ["imports"])
  try Test.eq(refused.status, 1)
  Test.assert(refused.said.include?("#{rules}:1: a core file may not import main"), refused.said)
end

def project(layout: Layout) -> Result[Void]
  home = layout.home
  game = "#{home}/#{layout.place}"
  for folder in ["_build", home, "#{home}/games", game]
    _ = Dir.mkdir(folder)
  end

  for folder in ["core", "test", "art"]
    _ = Dir.mkdir("#{game}#{folder}")
  end

  for path in FILES.keys
    try File.write_text("#{home}/#{path}", FILES[path])
  end

  for path in GAME_FILES.keys
    try File.write_text("#{game}#{path}", GAME_FILES[path])
  end

  try File.chmod("#{home}/blender", 0o755)
  _ = Path.remove("#{home}/game-kit")
  _ = Path.remove("#{home}/kit.just")
  try File.symlink("../..", "#{home}/game-kit")
  File.symlink("game-kit/kit.just", "#{home}/kit.just")
end

def just(layout: Layout, words: List[String]) -> Result[Ran] = run("just", words, layout.home)

def run(program: String, words: List[String], home: String) -> Result[Ran]
  options = Process.Options(chdir: home, env: {"BLENDER": try Path.resolve("#{home}/blender")})
  child = try Process.spawn_captured(program, words, options)
  output = try Process.output(child, 50000)
  ok(Ran(status: try Process.wait(child, 50000), said: output.stdout + output.stderr))
end
