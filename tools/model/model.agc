## Blender for the models of a game: `just model VERB [OPTIONS] ARGS`, which says
## in `one_game` if the game is in the root of its project.
##
## The work inside Blender is in `blender.py`, which takes a JSON request and
## writes a JSON reply. What the words and the replies mean is in `verbs.agc`.

import Mesh from "mesh"
import Verbs from "verbs"
import {Answer, Camera, Command, Format, Request, Source, Verb} from "verbs"

OUT = "build/models"

# The end of a Python traceback is its cause.
LOG_LINES = 12

struct Job
  verb: String
  source: String
  pieces: List[String]
  camera: Camera
  out: String
  reply: String
end

def main() -> Void
  case Verbs.parse(System.args(), System.env("one_game").unwrap_or("") == "true")
    ok(Command.Help(text)) -> puts(text)
    ok(Command.Run(request)) -> show(request, run(request))
    error(e) -> fail(e)
  end
end

private

def run(request: Request) -> Result[Answer]
  return ok(Verbs.doctor(try version(request.seconds * 1000))) if request.verb == Verb.Doctor

  source = Verbs.source_of(request)
  return error("no file #{source.path}", kind: Verbs.MISSING) if not File.stat(source.path).ok?

  reply = try blender(request, source)
  answer = try Verbs.answer(request, try Verbs.read_reply(reply))
  return ok(answer) if answer.pieces.empty? or not answer.failures.empty?

  ok(answer.with(lines: answer.lines + try write(request, source, answer.pieces)))
end

# The paths that it wrote.
def write(request: Request, source: Source, pieces: List[Mesh.Piece]) -> Result[List[String]]
  where = source.title
  if request.where.empty?
    where = ""
  end

  code = try Mesh.source(where, File.read_text(source.code).unwrap_or(""), pieces)
  _ = Dir.mkdir(source.assets)
  paths: List[String] = []
  for piece in pieces
    path = "#{source.assets}/#{piece.name}.mesh"
    file = try File.open(path, "write")
    try File.write_bytes(file, Mesh.bytes(piece))
    try File.close(file)
    paths = paths.push(path)
  end

  try File.write_text(source.code, code)
  child = try Process.spawn_captured(System.executable(), ["fmt", source.code])
  status = try Process.wait(child, 60000)
  output = try Process.output(child, 60000)
  return error("agentica fmt #{source.code} gave status #{status}: #{output.stderr}") if status != 0

  ok(paths.push(source.code))
end

def show(request: Request, result: Result[Answer]) -> Void
  case result
    error(e) -> fail(e)

    ok(answer) ->
      case request.format
        Format.Text -> answer.lines.each { |line| puts(line) }
        Format.Json -> puts(answer.json)
      end

      answer.failures.each { |line| IO.warn("just model: #{line}") }
      if not answer.failures.empty?
        System.exit(Verbs.FAILED)
      end
  end
end

def fail(e: Error) -> Void
  IO.warn("just model: #{e.message}")
  System.exit(Verbs.exit_code(e))
end

# Beside this program: the folder is the one of a game.
def script() -> Result[String] = Path.resolve("#{System.program_name()}/../blender.py")

def program() -> String = System.env("BLENDER").unwrap_or("blender")

def started(child: Result[Process]) -> Result[Process]
  case child
    ok(process) -> ok(process)
    error(e) -> error("cannot start #{program()} (#{e.message}): install Blender 4.3, or put its path in BLENDER")
  end
end

def version(limit: Int) -> Result[String]
  child = try started(Process.spawn_captured(program(), ["--version"]))
  output = try Process.output(child, limit)
  status = try Process.wait(child, limit)
  if status != 0 or output.stdout.strip.empty?
    return error("#{program()} --version gave status #{status}: #{output.stderr.strip}")
  end

  ok(output.stdout)
end

# The text of the reply.
def blender(request: Request, source: Source) -> Result[String]
  _ = Dir.mkdir("build")
  _ = Dir.mkdir(OUT)
  reply = "#{OUT}/reply-#{System.pid()}.json"
  log = "#{OUT}/blender-#{System.pid()}.log"
  job = Job(
    verb: request.verb.name.downcase,
    source: source.path,
    pieces: request.pieces,
    camera: Verbs.camera_of(request),
    out: "#{OUT}/#{source.title}-",
    reply: reply,
  )

  options = ["-b", "-q", "--factory-startup", "--python-exit-code", "1", "-P", try script(), "--", JSON.encode(job)]
  streams = Process.Options(out: log, err: log, pgroup: true)
  child = try started(Process.spawn(program(), options, streams))
  case Process.wait(child, request.seconds * 1000)
    error(e) ->
      Process.close(child)
      error("Blender was stopped after #{request.seconds} s (#{e.message}); see #{log}, or give more --timeout")

    ok(0) ->
      return error("Blender wrote no reply; see #{log}") if not File.stat(reply).ok?

      # All the pieces of a game pass the 1 MiB of read_text.
      text = try (try File.binread(reply)).decode("utf-8")
      try Path.remove(reply)
      try Path.remove(log)
      ok(text)

    ok(status) -> error("Blender failed with status #{status}; the end of #{log}:\n#{log_end(log)}")
  end
end

def log_end(log: String) -> String
  lines = File.read_text(log).unwrap_or("").strip.split("\n")
  lines.reverse.take(LOG_LINES).reverse.join("\n")
end
