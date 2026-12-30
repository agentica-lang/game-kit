## What `just model` understands and says, with no Blender.

import Verbs from "../model/verbs"
import {Answer, Camera, Command, Format, Request, Verb} from "../model/verbs"

LOOK = <<~JSON
  {"pieces": ["imp", "bow"], "looks": [
    {"name": "imp", "parts": 2, "triangles": 90, "size": [0.5, 1, 0.75], "sheet": "imp.png", "faults": [
      {"part": "band", "skin": "horn", "at": [0, 0.2, 0.3], "wrong": {"open_edges": 4, "inside_out": 1}}
    ]},
    {"name": "bow", "parts": 1, "triangles": 12, "size": [1, 1, 1], "sheet": "bow.png", "faults": []}
  ]}
JSON

struct Row
  args: List[String]
  request: Request
end

struct Wrong
  args: List[String]
  code: Int
  said: String
end

struct Broken
  blender: String
  args: List[String]
  said: String
end

struct Asked
  camera: Camera
end

def test_words_of_the_command() -> Result[Void]
  rows = [
    Row(args: ["list", "g"], request: Request(verb: Verb.List, where: "g")),
    Row(
      args: ["look", "g", "a", "b", "--format", "json"],
      request: Request(verb: Verb.Look, format: Format.Json, where: "g", pieces: ["a", "b"]),
    ),
    Row(
      args: ["look", "m.py", "a", "--timeout=9"],
      request: Request(verb: Verb.Look, seconds: 9, where: "m.py", pieces: ["a"]),
    ),
    Row(args: ["mesh", "g", "a"], request: Request(verb: Verb.Mesh, where: "g", pieces: ["a"])),
    Row(
      args: ["look", "g", "a", "--around", "90", "--down", "10", "--pixels", "64"],
      request: Request(verb: Verb.Look, where: "g", pieces: ["a"], around: 90, down: 10, pixels: 64),
    ),
    Row(args: ["icon", "g"], request: Request(verb: Verb.Icon, where: "g")),
    Row(args: ["doctor"], request: Request(verb: Verb.Doctor)),
  ]

  for row in rows
    try Test.eq(Verbs.parse(row.args), ok(Command.Run(row.request)))
  end

  alone = [
    Row(args: ["look", "a", "--down", "10"], request: Request(verb: Verb.Look, pieces: ["a"], down: 10)),
    Row(args: ["look", "m.py", "a"], request: Request(verb: Verb.Look, where: "m.py", pieces: ["a"])),
    Row(args: ["mesh"], request: Request(verb: Verb.Mesh)),
    Row(args: ["icon"], request: Request(verb: Verb.Icon)),
  ]

  for row in alone
    try Test.eq(Verbs.parse(row.args, true), ok(Command.Run(row.request)))
  end

  try Test.error?(Verbs.parse(["icon", "g"], true))
  for args in [["help"], ["--help"], ["help", "help"], ["help", "look"], ["look", "-h"]]
    case try Verbs.parse(args)
      Command.Help(text) -> try Test.assert(text.include?("just model"), "no help in #{text}")
      Command.Run(_) -> try Test.assert(false, "#{args} runs")
    end
  end

  ok()
end

def test_scripts_that_write_images() -> Result[Void]
  for script in [["atlas", "build.py", "assets"], ["icon", "icon.py", "icon"]]
    case try Verbs.parse([script[0], "g"])
      Command.Help(_) -> try Test.assert(false, "#{script} gives help")
      Command.Run(request) -> try Test.eq(Verbs.source_of(request).path, "games/g/art/#{script[1]}")
    end

    answer = try reply_to([script[0], "g"], "{\"written\": []}")
    try Test.eq(answer.failures, ["games/g/art/#{script[1]} wrote no image in games/g/#{script[2]}/"])
  end

  Test.eq(Verbs.source_of(Request(verb: Verb.Icon)).path, "art/icon.py")
end

def test_files_of_a_game_in_the_root() -> Result[Void]
  source = Verbs.source_of(Request(verb: Verb.Mesh))
  Test.eq(
    [source.path, source.title, source.code, source.assets],
    ["art/models.py", "game", "screen/models.agc", "assets"],
  )
end

def test_camera_of_the_game() -> Result[Void]
  try Test.eq(Verbs.camera_of(Request(verb: Verb.Look)), Camera(way: [-0.0, -0.574, 0.819], pixels: 128))
  behind = Verbs.camera_of(Request(verb: Verb.Look, around: 90, down: 0)).way
  try Test.assert(behind[0] == -1.0 and behind[1].abs < 0.001 and behind[2] == 0.0, "#{behind}")

  # From above, a turn of the camera still turns the picture, also one that is not of 45.
  for around in [0, 30, 45, 200]
    way = Verbs.camera_of(Request(verb: Verb.Look, around: around, down: 90)).way
    turn = around.to_f * Verbs.DEGREE
    try Test.assert((way[0] + Math.sin(turn) * 0.001).abs < 0.000001, "#{around}: #{way}")
    try Test.assert((way[1] + Math.cos(turn) * 0.001).abs < 0.000001, "#{around}: #{way}")
  end

  ok()
end

def test_exit_codes() -> Result[Void]
  rows = [
    Wrong(args: ["paint"], code: Verbs.USAGE, said: "no verb 'paint'"),
    Wrong(args: ["help", "paint"], code: Verbs.USAGE, said: "no verb 'paint'"),
    Wrong(args: ["look"], code: Verbs.USAGE, said: "missing argument <WHERE>"),
    Wrong(args: ["look", "g", "--format", "xml"], code: Verbs.USAGE, said: "invalid value for --format"),
    Wrong(args: ["mesh", "g", "--pixels", "64"], code: Verbs.USAGE, said: "unknown option --pixels"),
    Wrong(args: ["look", "g", "--down", "91"], code: Verbs.USAGE, said: "invalid value for --down"),
    Wrong(args: ["look", "g", "imp", "cow"], code: Verbs.NOT_FOUND, said: "no piece 'cow'; there are: imp, bow"),
  ]

  for row in rows
    case reply_to(row.args, LOOK)
      ok(_) -> try Test.assert(false, "#{row.args} is good")

      error(e) ->
        try Test.eq(Verbs.exit_code(e), row.code)
        try Test.assert(e.message.start_with?(row.said), e.message)
    end
  end

  try Test.error?(reply_to(["look", "g", "imp", "imp"], LOOK))
  bad = "{\"pieces\": [\"Imp\"], \"meshes\": [{\"name\": \"Imp\", \"parts\": [], \"off\": 0, \"sheet\": \"\"}]}"
  try Test.error?(reply_to(["mesh", "g"], bad))
  for verb in ["list", "look", "mesh", "atlas", "icon"]
    try Test.error?(reply_to([verb, "g"], "{}"))
  end

  try Test.error?(reply_to(["look", "g"], "{\"pieces\": [\"imp\"]}"))
  case reply_to(["list", "g"], "{\"pieces\": []}")
    ok(_) -> Test.assert(false, "a file with no MODELS is good")
    error(e) -> Test.eq(Verbs.exit_code(e), Verbs.NOT_FOUND)
  end
end

def test_look_names_the_part_with_faults() -> Result[Void]
  answer = try reply_to(["look", "g"], LOOK)
  try Test.eq(
    answer.lines,
    [
      "imp: 2 parts, 90 triangles, 0.5 x 1.0 x 0.75 units",
      "  FAULT band (horn, at 0.0 0.2 0.3): edges that do not join two faces (4), inside out (1)",
      "  imp.png",
      "bow: 1 parts, 12 triangles, 1.0 x 1.0 x 1.0 units",
      "  bow.png",
    ],
  )

  Test.eq(answer.failures, ["faults in imp"])
end

def test_versions_of_blender() -> Result[Void]
  good = ["Blender 4.3.2\n\tbuild date", "Blender 4.4.0", "Blender 4.5"].map { |said|
    Verbs.doctor(said).failures.size
  }

  try Test.eq(good, [0, 0, 0])
  Test.eq(["Blender 4.2.0 LTS", "Blender 5.0.0", "?"].map { |said| Verbs.doctor(said).failures.size }, [1, 1, 1])
end

# With programs in the place of Blender, from a folder of its own.
def test_failures_of_the_program() -> Result[Void]
  home = "_build/model_test"
  _ = Dir.mkdir("_build")
  _ = Dir.mkdir(home)
  try File.write_text("#{home}/m.py", "")
  try File.write_text("#{home}/slow", "#!/bin/sh\nexec sleep 30\n")
  try File.chmod("#{home}/slow", 0o755)
  slow = try Path.resolve("#{home}/slow")
  rows = [
    Broken(blender: "/no/blender", args: ["list", "m.py"], said: "cannot start /no/blender"),
    Broken(blender: "/bin/false", args: ["doctor"], said: "gave status 1"),
    Broken(blender: "/bin/false", args: ["look", "m.py"], said: "Blender failed with status 1"),
    Broken(blender: "/bin/true", args: ["look", "m.py"], said: "wrote no reply"),
    Broken(blender: slow, args: ["look", "m.py", "--timeout", "1"], said: "stopped after 1 s"),
  ]

  program = try Path.resolve("tools/model/model.agc")
  for row in rows
    options = Process.Options(chdir: home, env: {"BLENDER": row.blender})
    child = try Process.spawn_captured(System.executable(), [program] + row.args, options)
    output = try Process.output(child, 20000)
    try Test.eq(try Process.wait(child, 20000), Verbs.FAILED)
    try Test.assert(output.stderr.include?(row.said), output.stderr)
  end

  try records_its_request(home, program)
  try takes_a_long_reply(home, program)
  logs = "#{home}/build/models"
  for name in try Dir.list(logs)
    try Path.remove("#{logs}/#{name}")
  end

  ok()
end

# More than the 1 MiB of `File.read_text`.
def takes_a_long_reply(home: String, program: String) -> Result[Void]
  try File.write_text(
    "#{home}/long",
    <<~SH,
      #!/bin/sh
      for last; do :; done
      reply=$(printf %s "$last" | sed 's/.*"reply": *"\\([^"]*\\)".*/\\1/')
      { printf '{"pieces": ["imp"], "refused": "", "more": "'; head -c 1100000 /dev/zero | tr '\\0' a; printf '"}'; } > "$reply"
    SH
  )

  try File.chmod("#{home}/long", 0o755)
  options = Process.Options(chdir: home, env: {"BLENDER": try Path.resolve("#{home}/long")})
  child = try Process.spawn_captured(System.executable(), [program, "list", "m.py"], options)
  output = try Process.output(child, 20000)
  try Test.eq(try Process.wait(child, 20000), 0)
  Test.assert(output.stdout.include?("imp"), output.stderr)
end

# What Blender is asked for: the last word that the program gets.
def records_its_request(home: String, program: String) -> Result[Void]
  try File.write_text("#{home}/keep", "#!/bin/sh\nfor last; do :; done\nprintf %s \"$last\" > asked.json\nexit 1\n")
  try File.chmod("#{home}/keep", 0o755)
  _ = Path.remove("#{home}/asked.json")
  options = Process.Options(chdir: home, env: {"BLENDER": try Path.resolve("#{home}/keep")})
  words = [program, "look", "m.py", "a", "--around", "90", "--down", "15", "--pixels", "60"]
  child = try Process.spawn_captured(System.executable(), words, options)
  _ = try Process.output(child, 20000)
  try Test.eq(try Process.wait(child, 20000), Verbs.FAILED)
  asked = try JSON.decode(try File.read_text("#{home}/asked.json"), Asked)
  Test.eq(asked.camera, Verbs.camera_of(Request(verb: Verb.Look, around: 90, down: 15, pixels: 60)))
end

def reply_to(args: List[String], text: String) -> Result[Answer]
  case try Verbs.parse(args)
    Command.Help(_) -> error("help")
    Command.Run(request) -> Verbs.answer(request, try Verbs.read_reply(text))
  end
end
