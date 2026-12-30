## The verdicts of `tools/check_file_size.agc`, with a limit of 10.

import CheckFileSize from "../check_file_size"
import {Measured} from "../check_file_size"

struct Row
  name: String
  lines: Int
  cap: Optional[Int] = none
  failures: List[String] = []
  hints: List[String] = []
end

def test_verdicts() -> Result[Void]
  rows = [
    Row(name: "under", lines: 9),
    Row(name: "at the limit", lines: 10),
    Row(name: "over", lines: 11, failures: ["a.agc: 11 lines of code, limit 10"]),
    Row(name: "at its cap", lines: 20, cap: some(20)),
    Row(name: "over its cap", lines: 21, cap: some(20), failures: ["a.agc: 21 lines of code, cap 20"]),
    Row(
      name: "under its cap",
      lines: 19,
      cap: some(20),
      hints: ["hint: a.agc has 19 lines of code: lower its cap from 20"],
    ),
    Row(
      name: "a cap not needed",
      lines: 10,
      cap: some(20),
      hints: ["hint: a.agc is within the limit: remove its cap"],
    ),
  ]

  for row in rows
    caps: Map[String, Int] = {}
    case row.cap
      some(cap) -> caps = {"a.agc": cap}
      none -> nil
    end

    verdict = CheckFileSize.judge([Measured(path: "a.agc", lines: row.lines)], 10, caps)
    failures = verdict.failures.map { |line| line.replace(": #{CheckFileSize.ADVICE}", "") }
    try Test.eq("#{row.name}: #{failures} #{verdict.hints}", "#{row.name}: #{row.failures} #{row.hints}")
  end

  gone = CheckFileSize.judge([], 10, {"a.agc": 20})
  Test.eq(gone.failures, ["a.agc: has a cap but is not measured: remove the cap"])
end

def test_what_counts() -> Result[Void]
  lines = ["# a comment", "", "   ", "  # indented", "x = \"# not a comment\"", "y = 1 # after code", "end\r"]
  try Test.eq(CheckFileSize.code_lines(lines), 3)
  try Test.eq(CheckFileSize.code_lines([]), 0)
  atlas = ["# Written by art/build.py: the cells."]
  try Test.eq(CheckFileSize.generated?("games/g/atlas.agc", atlas), true)
  try Test.eq(CheckFileSize.generated?("games/g/rules.agc", atlas), false)
  Test.eq(CheckFileSize.generated?("games/g/atlas.agc", ["# By hand."]), false)
end
