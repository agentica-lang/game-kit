## The `.agc` files that the checks of this folder read.

## The `.agc` files among `roots`, files or folders, sorted by path. An error
## when there is none, so that a check of nothing does not pass.
def all(roots: List[String]) -> Result[List[String]]
  paths: List[String] = []
  for root in roots
    case under(root)
      ok(found) -> paths = paths + found
      error(e) -> return error("cannot read #{root}: #{e.message}")
    end
  end

  return error("no .agc file to read: `just size` and `just imports` say which ones there are") if paths.empty?

  ok(paths.sort)
end

private

def under(path: String) -> Result[List[String]]
  return ok([path].select { |name| name.end_with?(".agc") }) if (try File.stat(path)).kind != "directory"

  paths: List[String] = []
  for name in try Dir.list(path)
    # `check` and `test` write in `_build` while this reads.
    next if name == "deps" or name == "_build" or name.start_with?(".")

    paths = paths + try under("#{path}/#{name}")
  end

  ok(paths)
end
