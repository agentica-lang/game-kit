## What the words of `just model` ask for, and what a reply of Blender means.
## Nothing here starts a program or reads a file.

import OP from "std/option_parser"
import {Arg, Kind, Opt} from "std/option_parser"
import Regex from "std/regex"
import Mesh from "mesh"

PROGRAM = "just model"

FAILED = 1

USAGE = 2

NOT_FOUND = 3

# In radians.
DEGREE = 0.017453292519943295

## The kind of an error about a game, a file or a piece that does not exist.
MISSING = "model.missing"

## The kind of an error in the words of the command.
BAD_USAGE = "model.usage"

HELP_WORDS = ["help", "-h", "--help"]

HELP = <<~TEXT
  Blender for the models of a game.

  Usage: just model VERB [OPTIONS] ARGS

  Verbs:
    list    List the pieces of a game
    look    Draw pieces from all sides, and check their meshes
    mesh    Write pieces for a 3D game, part by part, after a check
    atlas   Render the images of a game with its art/build.py
    icon    Render the icon of its app with its art/icon.py
    doctor  Say if Blender is here, and if its version will do
    help    Print this message, or the help of a verb

  WHERE is a game that has games/NAME/art/models.py, or the path of a file like
  it. In a project of one game, with main.agc in its root, WHERE and GAME are left
  out, or WHERE is a path: the files are art/models.py and those beside it.
  The file is Python with a dictionary MODELS, from the name of a piece to the function
  that makes it. A path starts at the root of the repo. Results go to
  build/models/WHERE-PIECE, with only the name of the file: two files with one
  name write over each other. For the pieces that it is given, mesh writes
  assets/PIECE.mesh of the game, and their joints in its screen/models.agc,
  where the other pieces stay. For a path both go to build/models.
  In look, --around, --down and --pixels are the camera of the game.
  With --format json, stdout has one document;
  errors always go to stderr. BLENDER can hold the path of Blender.

  Exit codes: 0 good; 1 a check found faults, or Blender failed; 2 bad usage;
  3 the game, the file or the piece does not exist.
TEXT

# Only 4.3 was tried. From 5.0 EEVEE has another name.
OLDEST = 403

NEWEST = 499

FAULTS = {
  "open_edges": "edges that do not join two faces",
  "turned_faces": "edges between faces that look opposite ways",
  "loose_points": "loose points",
  "inside_out": "inside out",
  "mirrored": "mirrored by a negative scale",
}

enum Verb
  List
  Look
  Mesh
  Atlas
  Icon
  Doctor
end

enum Format
  Text
  Json
end

enum Command
  Help(String)
  Run(Request)
end

struct Request
  verb: Verb
  format: Format = Format.Text
  seconds: Int = 600
  # Empty for the one game of a project.
  where: String = ""
  pieces: List[String] = []
  # The camera of the game, for a piece that looks along +x: degrees from its right
  # side over its back, degrees over the ground, and pixels for one unit.
  around: Int = 0
  down: Int = 55
  pixels: Int = 128
end

## Where the camera of the game stands, as a way from the middle of the piece, and
## the pixels of one unit.
struct Camera
  way: List[Float]
  pixels: Int
end

## The Python file to run, and the word that its results start with.
struct Source
  path: String
  title: String
  # Where `mesh` writes the code, and the folder of its meshes.
  code: String = ""
  assets: String = ""
end

## The files of `pieces` are to be written where `source_of` says, when there are no
## failures.
struct Answer
  lines: List[String]
  json: String
  pieces: List[Mesh.Piece] = []
  failures: List[String] = []
end

## What `blender.py` writes: a verb fills its part, and a part that is not there
## is an error.
struct Reply
  pieces: Optional[List[String]] = none
  looks: Optional[List[Look]] = none
  meshes: Optional[List[Mesh.Piece]] = none
  written: Optional[List[String]] = none
  refused: String = ""
end

struct Look
  name: String
  parts: Int
  triangles: Int
  size: List[Float]
  faults: List[Fault]
  sheet: String
end

struct Fault
  part: String
  skin: String
  at: List[Float]
  wrong: Map[String, Int]
end

struct Doctor
  version: String
  good: Bool
end

## With `one_game` the words do not name a game: it is the one in the root.
def parse(args: List[String], one_game: Bool = false) -> Result[Command]
  return ok(Command.Help(HELP.strip)) if args.empty? or (args.size == 1 and HELP_WORDS.include?(args[0]))

  if args[0] == "help"
    return parse(["help"]) if HELP_WORDS.include?(args[1])

    return parse([args[1], "--help"], one_game)
  end

  case Verb.values.find { |verb| verb.name.downcase == args[0] }
    error(_) -> error("no verb '#{args[0]}'\nTry '#{PROGRAM} help'", kind: BAD_USAGE)
    ok(verb) -> parse_verb(verb, args.drop(1), one_game)
  end
end

def source_of(request: Request) -> Source
  where = request.where
  game = home_of(request)
  if request.verb == Verb.Atlas
    Source(path: "#{game}art/build.py", title: where)
  elsif request.verb == Verb.Icon
    Source(path: "#{game}art/icon.py", title: where)
  elsif where.end_with?(".py")
    title = where.split("/").last.replace(".py", "")
    Source(path: where, title: title, code: "build/models/#{title}.agc", assets: "build/models")
  else
    title = where
    if where.empty?
      title = "game"
    end

    Source(path: "#{game}art/models.py", title: title, code: "#{game}screen/models.agc", assets: "#{game}assets")
  end
end

def camera_of(request: Request) -> Camera
  around = request.around.to_f * DEGREE
  down = request.down.to_f * DEGREE
  # Never straight down, or the picture has no upper side.
  far = thousandths(Math.cos(down)).clamp(0.001, 1.0)
  Camera(way: [-Math.sin(around) * far, -Math.cos(around) * far, thousandths(Math.sin(down))], pixels: request.pixels)
end

def read_reply(text: String) -> Result[Reply] = JSON.decode(text, Reply)

def exit_code(e: Error) -> Int
  return USAGE if e.is_a?(BAD_USAGE)
  return NOT_FOUND if e.is_a?(MISSING)

  FAILED
end

def answer(request: Request, reply: Reply) -> Result[Answer]
  if [Verb.Atlas, Verb.Icon].include?(request.verb)
    return ok(rendered(request, try reply.written.to_result("the reply of Blender has no images")))
  end

  pieces = try reply.pieces.to_result("the reply of Blender has no pieces")
  try check_pieces(request.pieces, pieces)
  return error(reply.refused) if not reply.refused.empty?

  case request.verb
    Verb.List -> ok(Answer(lines: pieces, json: JSON.encode({"pieces": pieces})))
    Verb.Look -> ok(looked(try reply.looks.to_result("the reply of Blender has no looks")))
    Verb.Mesh ->
      meshes = try reply.meshes.to_result("the reply of Blender has no meshes")
      try check_names(meshes)
      ok(meshed(meshes))
    Verb.Atlas -> error("atlas has no pieces")
    Verb.Icon -> error("icon has no pieces")
    Verb.Doctor -> error("doctor reads no reply")
  end
end

## `said` is what `blender --version` prints.
def doctor(said: String) -> Answer
  version = said.split("\n")[0].replace("Blender", "").strip
  numbers = (version.split(".") + ["0"]).map { |piece| piece.to_i.unwrap_or(0) }
  number = numbers[0] * 100 + numbers[1]
  good = number >= OLDEST and number <= NEWEST
  failures: List[String] = []
  if not good
    failures = ["Blender #{version} will not do: use one from 4.3 to 4.5 (4.3.2 is the one that was tried)"]
  end

  Answer(lines: ["Blender #{version}"], json: JSON.encode(Doctor(version: version, good: good)), failures: failures)
end

private

# The folder of the game, as the start of a path.
def home_of(request: Request) -> String
  return "" if request.where.empty?

  "games/#{request.where}/"
end

def parse_verb(verb: Verb, args: List[String], one_game: Bool) -> Result[Command]
  has_path = [Verb.List, Verb.Look, Verb.Mesh].include?(verb) and args.any? { |word| word.end_with?(".py") }
  named = verb != Verb.Doctor and (not one_game or has_path)
  parser = parser_of(verb, named)
  case OP.parse(parser, args)
    error(e) ->
      return ok(Command.Help(OP.usage(parser).strip)) if OP.help?(e.message)

      # The parser starts with the name of the program, and so does `main`.
      error(e.message.split(": ").drop(1).join(": "), kind: BAD_USAGE)

    ok(parsed) ->
      format = Format.Text
      if OP.string(parsed, "format") == "json"
        format = Format.Json
      end

      request = Request(verb: verb, format: format, seconds: OP.int(parsed, "timeout"))
      if named
        request = request.with(where: OP.string(parsed, "where"))
      end

      case verb
        Verb.Doctor -> ok(Command.Run(request))
        Verb.List -> ok(Command.Run(request))
        Verb.Atlas -> ok(Command.Run(request))
        Verb.Icon -> ok(Command.Run(request))
        Verb.Look -> ok(Command.Run(seen(request, parsed)))
        # Its check counts pixels, so its pictures always have one size.
        Verb.Mesh -> ok(Command.Run(request.with(pieces: OP.rest(parsed))))
      end
  end
end

def seen(request: Request, parsed: OP.Parsed) -> Request
  request.with(
    pieces: OP.rest(parsed),
    around: OP.int(parsed, "around"),
    down: OP.int(parsed, "down"),
    pixels: OP.int(parsed, "pixels"),
  )
end

def parser_of(verb: Verb, named: Bool) -> OP.Parser
  where = [Arg(name: "where", metavar: "WHERE", help: "a game, or the path of a file with MODELS")]
  game = [Arg(name: "where", metavar: "GAME", help: "a folder of games/")]
  if not named
    where = []
    game = []
  end

  shared = [
    Opt(name: "format", choices: ["text", "json"], default: "text", help: "what stdout has"),
    Opt(name: "timeout", kind: Kind.Int, default: "600", min: some(1), metavar: "SECONDS", help: "limit for Blender"),
  ]

  camera = (
    shared +
    [
      degrees("around", 0, 359, "the camera of the game: 0 a side, 90 behind, 270 the front"),
      degrees("down", 55, 90, "its height: 0 level with the piece, 90 from above"),
      Opt(
        name: "pixels",
        kind: Kind.Int,
        default: "128",
        min: some(8),
        max: some(512),
        metavar: "N",
        help: "one unit of the model on the screen; smaller when a picture would pass 1024",
      ),
    ]
  )

  name = "#{PROGRAM} #{verb.name.downcase}"
  case verb
    Verb.List -> OP.new(name, "List the pieces of a game.", where, shared)
    Verb.Look -> OP.new(name, "Draw pieces, or all of them, and check their meshes.", where, camera, "PIECE")
    Verb.Mesh -> OP.new(name, "Write pieces, or all of them, for a 3D game.", where, shared, "PIECE")
    Verb.Atlas -> OP.new(name, "Render the images of a game with its art/build.py.", game, shared)
    Verb.Icon -> OP.new(name, "Render the icon of the app of a game with its art/icon.py.", game, shared)
    Verb.Doctor -> OP.new(name, "Say if Blender is here, and if its version will do.", [], shared)
  end
end

def thousandths(number: Float) -> Float = (number * 1000.0).round.to_f / 1000.0

def degrees(name: String, default: Int, most: Int, help: String) -> Opt
  Opt(name: name, kind: Kind.Int, default: default.to_s, min: some(0), max: some(most), metavar: "DEGREES", help: help)
end

def check_pieces(wanted: List[String], there: List[String]) -> Result[Void]
  return error("the file has no MODELS, the dictionary of its pieces", kind: MISSING) if there.empty?

  for name in wanted
    return error("the piece '#{name}' is there twice", kind: BAD_USAGE) if wanted.count { |one| one == name } > 1
    return error("no piece '#{name}'; there are: #{there.join(", ")}", kind: MISSING) if not there.include?(name)
  end

  ok()
end

# A name becomes a constant and the name of a file.
def check_names(pieces: List[Mesh.Piece]) -> Result[Void]
  for piece in pieces
    if not Regex.match?(piece.name, try Regex.compile("^[a-z][a-z0-9_]*$"))
      return error("the piece '#{piece.name}' needs another name: small letters, digits and _")
    end
  end

  ok()
end

def looked(looks: List[Look]) -> Answer
  broken = looks.select { |look| not look.faults.empty? }
  failures: List[String] = []
  if not broken.empty?
    failures = ["faults in #{broken.map { |look| look.name }.join(", ")}"]
  end

  Answer(lines: looks.flat_map { |look| look_lines(look) }, json: JSON.encode({"looks": looks}), failures: failures)
end

def meshed(pieces: List[Mesh.Piece]) -> Answer
  Answer(
    lines: pieces.flat_map { |piece| mesh_lines(piece) },
    json: JSON.encode({"sheets": pieces.map { |piece| piece.sheet }}),
    pieces: pieces,
    failures: pieces.flat_map { |piece| Mesh.failures(piece) },
  )
end

def mesh_lines(piece: Mesh.Piece) -> List[String]
  lines = piece.parts.map do |part|
    data = Base64.decode64(part.data)
    case Mesh.check(data)
      error(e) -> "  FAULT #{part.name} #{e.message}"
      ok(found) ->
        size = "#{found.vertices} vertices, #{found.triangles} triangles, #{data.length} bytes"
        "  #{part.name}: #{size}, joint at #{part.at.map { |side| side.to_s }.join(" ")}"
    end
  end

  ["#{piece.name}: #{piece.parts.size} parts"] + lines + ["  #{piece.sheet}"]
end

def look_lines(look: Look) -> List[String]
  size = look.size.map { |side| side.to_s }.join(" x ")
  head = "#{look.name}: #{look.parts} parts, #{look.triangles} triangles, #{size} units"
  [head] + look.faults.map { |fault| "  FAULT #{fault_text(fault)}" } + ["  #{look.sheet}"]
end

def fault_text(fault: Fault) -> String
  place = fault.at.map { |side| side.to_s }.join(" ")
  wrong = fault.wrong.keys.map { |kind| "#{FAULTS.get(kind).unwrap_or(kind)} (#{fault.wrong[kind]})" }
  "#{fault.part} (#{fault.skin}, at #{place}): #{wrong.join(", ")}"
end

def rendered(request: Request, written: List[String]) -> Answer
  failures: List[String] = []
  if written.empty?
    folder = "assets"
    if request.verb == Verb.Icon
      folder = "icon"
    end

    failures = ["#{source_of(request).path} wrote no image in #{home_of(request)}#{folder}/"]
  end

  Answer(lines: written, json: JSON.encode({"written": written}), failures: failures)
end
