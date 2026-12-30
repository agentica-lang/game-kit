## Fails when a file has too many lines of code, a sign that it holds more than
## one subject. `just size` runs it from the repo root, with the files and
## folders to read:
##
##     agentica tools/check_file_size.agc games packages
##
## A line of code is one that is not empty and does not start with `#`. The
## atlas that a script writes is not measured. A file in `CAPS` is over the
## limit today: its cap may only go down.

import Sources from "sources"

LINE_LIMIT = 500

CAPS: Map[String, Int] = {}

ADVICE = "split it into files by subject, never squeeze lines; a new or higher cap needs the owner's OK"

LARGEST_SHOWN = 5

# The first line that art/build.py writes in an atlas.agc.
ATLAS_MARK = "# Written by art/build.py"

struct Measured
  path: String
  lines: Int
end

struct Verdict
  failures: List[String]
  hints: List[String]
end

def main() -> Void
  case measure_all()
    error(e) ->
      IO.warn("check_file_size: #{e.message}")
      System.exit(1)

    ok(files) ->
      verdict = judge(files, LINE_LIMIT, CAPS)
      verdict.hints.each { |line| puts(line) }
      verdict.failures.each { |line| puts(line) }
      if verdict.failures.empty?
        puts("check_file_size: ok, #{files.size} files, none over its limit; the largest:")
      else
        puts("check_file_size: failed; the largest of #{files.size} files:")
      end

      files.sort_by { |file| 0 - file.lines }.take(LARGEST_SHOWN).each { |file| puts("  #{file.lines} #{file.path}") }
      if not verdict.failures.empty?
        System.exit(1)
      end
  end
end

def judge(files: List[Measured], limit: Int, caps: Map[String, Int]) -> Verdict
  failures: List[String] = []
  hints: List[String] = []
  for file in files
    case caps.get(file.path)
      none ->
        if file.lines > limit
          failures = failures.push("#{file.path}: #{file.lines} lines of code, limit #{limit}: #{ADVICE}")
        end

      some(cap) ->
        if file.lines > cap
          failures = failures.push("#{file.path}: #{file.lines} lines of code, cap #{cap}: #{ADVICE}")
        elsif file.lines <= limit
          hints = hints.push("hint: #{file.path} is within the limit: remove its cap")
        elsif file.lines < cap
          hints = hints.push("hint: #{file.path} has #{file.lines} lines of code: lower its cap from #{cap}")
        end
    end
  end

  paths = files.map { |file| file.path }
  gone = caps.keys.select { |path| not paths.include?(path) }
  stale = gone.map { |path| "#{path}: has a cap but is not measured: remove the cap" }

  Verdict(failures: failures + stale, hints: hints)
end

def code_lines(lines: List[String]) -> Int
  lines.count do |line|
    text = line.strip
    not text.empty? and not text.start_with?("#")
  end
end

def generated?(path: String, lines: List[String]) -> Bool
  path.end_with?("/atlas.agc") and not lines.empty? and lines[0].start_with?(ATLAS_MARK)
end

private

def measure_all() -> Result[List[Measured]]
  files: List[Measured] = []
  for path in try Sources.all(System.args())
    lines = try File.foreach(path).to_a
    if not generated?(path, lines)
      files = files.push(Measured(path: path, lines: code_lines(lines)))
    end
  end

  ok(files)
end
