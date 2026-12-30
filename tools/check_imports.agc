## Fails when a file imports what its part may not, so that the rules of a game
## need no host and the screen does not run its logic. `just imports` runs it from
## the repo root, with the files and folders to read:
##
##     agentica tools/check_imports.agc games packages
##
## An import is an `import` or a `host module` block; `std/` is free. Both come
## from `agentica outline`, so they are read as the compiler reads them: the
## same answers in the process (`std/analysis`) take seconds to compile.

import Sources from "sources"

## The parts of a game and what each may import: files of these parts,
## `packages` for `pkg/`, `drawing` for the packages of DRAWING, and host modules by name. A part is a folder
## of the game, or one file there with its name. A game has those it needs.
ALLOWED = {
  "core": ["core", "packages"],
  "link": ["core", "Link"],
  "logic": ["core", "link", "logic", "packages"],
  "screen": ["core", "link", "screen", "sound", "packages", "drawing", "Canvas"],
  "sound": ["core", "sound", "Sound"],
}

## The programs of a game, beside its folders. They put the parts together and
## may import all, as the files of `test/`.
PROGRAMS = ["main.agc", "search.agc", "simulate.agc", "smoke.agc", "stress.agc"]

## The packages that draw: of all packages, only they may import `Canvas`, and
## of the parts of a game, only `screen` may import them.
DRAWING = ["packages/sprites", "packages/hud"]

UNLISTED_ADVICE = "put it in the folder of its part: #{ALLOWED.keys.join(", ")}"

GAME_ADVICE = (
  "move what needs it to a file of a part that may import it, and pass values or orders between them; " +
  "changing ALLOWED needs the owner's OK"
)

PACKAGE_ADVICE = (
  "a package takes and returns values: the game imports the host and joins the packages; " +
  "DRAWING has the ones that draw, and another one needs the owner's OK"
)

struct Import
  spec: String
  line: Int
end

struct Source
  path: String
  imports: List[Import]
  hosts: List[Import]
end

# The parts of `agentica outline --json` that are read.
struct Outline
  imports: List[Found]
  items: List[Item]
end

struct Found
  path: String
  span: Span
end

struct Item
  name: String
  signature: String
  span: Span
end

struct Span
  range: Region
end

struct Region
  start: Start
end

struct Start
  line: Int
end

def main() -> Void
  case read_all()
    error(e) ->
      IO.warn("check_imports: #{e.message}")
      System.exit(1)

    ok(files) ->
      failures = judge(files)
      failures.each { |line| puts(line) }
      if not failures.empty?
        System.exit(1)
      end

      puts("check_imports: ok, #{files.size} files")
  end
end

def judge(files: List[Source]) -> List[String]
  files.flat_map do |file|
    case part_of(file.path)
      none -> ["#{file.path}: of no part: #{UNLISTED_ADVICE}"]
      some(part) -> breaches(file, part)
    end
  end
end

def read(path: String) -> Result[Source]
  args = ["outline", "--json", path]
  child = try Process.spawn_captured(System.executable(), args)
  status = try Process.wait(child, 30000)
  output = try Process.output(child, 30000)
  return error("#{path}: #{output.stderr.strip}") if status != 0

  outline = try JSON.decode(output.stdout, Outline)
  imports = outline.imports.map { |found| Import(spec: found.path, line: found.span.range.start.line) }
  blocks = outline.items.select { |item| item.signature.start_with?("host module ") }
  hosts = blocks.map { |item| Import(spec: item.name, line: item.span.range.start.line) }

  ok(Source(path: path, imports: imports, hosts: hosts))
end

private

def read_all() -> Result[List[Source]]
  paths = try Sources.all(System.args())
  found = Task.map(paths, 4, 60000, &read)
  files: List[Source] = []
  for result in found
    files = files.push(try result)
  end

  ok(files)
end

# None for a file that is not a program nor in a part.
def part_of(path: String) -> Optional[String]
  return some("package") if path.start_with?("packages/")

  home = home_of(path)
  return none if not path.start_with?(home)

  pieces = path.slice(home.length, path.length - home.length).split("/")
  return some("main") if pieces[0] == "test" or (pieces.size == 1 and PROGRAMS.include?(pieces[0]))

  part = pieces[0].replace(".agc", "")
  return some(part) if ALLOWED.has_key?(part)
  none
end

# The folder of the game or the package of a file: "" for a game in the root.
def home_of(path: String) -> String
  pieces = path.split("/")
  return "" if not ["games", "packages"].include?(pieces[0])

  "#{pieces.take(2).join("/")}/"
end

def breaches(file: Source, part: String) -> List[String]
  return [] if part == "main"

  imported = file.imports.flat_map do |found|
    reach(file.path, found.spec).to_a.map(->(word) { Import(spec: word, line: found.line) })
  end

  # A package only reaches its own files.
  allowed = ALLOWED.get(part).unwrap_or(["package"])
  if DRAWING.include?(file.path.split("/").take(2).join("/"))
    allowed = allowed.push("Canvas")
  end

  advice = GAME_ADVICE
  if part == "package"
    advice = PACKAGE_ADVICE
  end

  (imported + file.hosts)
    .select { |found| not allowed.include?(found.spec) }
    .map { |found| "#{file.path}:#{found.line}: a #{part} file may not import #{found.spec}: #{advice}" }
end

# What `spec` reaches, as a word of ALLOWED, or else as itself, which no part
# may import. None for std/.
def reach(path: String, spec: String) -> Optional[String]
  return none if spec.start_with?("std/")
  return some(host_of(spec)) if spec.start_with?("pkg/micro/") or spec.start_with?("pkg/canvas/")
  if spec.start_with?("pkg/")
    return some("drawing") if DRAWING.include?("packages/#{spec.split("/")[1]}")
    return some("packages")
  end

  return some(spec) if spec.start_with?("/")

  target = resolve(path, spec)
  return some(target) if home_of("#{target}.agc") != home_of(path)

  some(part_of("#{target}.agc").unwrap_or(target))
end

# The host module of a board file of micro or of the package canvas: `.../canvas` is of Canvas.
def host_of(spec: String) -> String
  name = spec.split("/").last
  name.slice(0, 1).upcase + name.slice(1, name.length - 1)
end

def resolve(path: String, spec: String) -> String
  pieces = path.split("/")
  folder = pieces.take(pieces.size - 1)
  for piece in spec.split("/")
    if piece == ".." and not folder.empty? and folder.last != ".."
      folder = folder.take(folder.size - 1)
    elsif piece != "."
      folder = folder.push(piece)
    end
  end

  folder.join("/")
end
