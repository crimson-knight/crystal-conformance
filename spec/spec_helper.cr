require "spec"
require "file_utils"
require "../src/conformance"

# The case root of this repository, used by specs that read the real cases.
CASE_ROOT = File.expand_path("../cases", __DIR__)

# Yields a fresh, empty folder and removes it afterward.
def with_scratch_directory(& : String ->) : Nil
  directory = File.tempname("conformance_spec")
  Dir.mkdir_p(directory)
  yield directory
ensure
  FileUtils.rm_rf(directory) if directory
end

# Writes a case program with *header* under *root* at *relative_path*, plus
# any sidecar files given as extension => contents.
def write_case(root : String, relative_path : String, header : String,
               sidecars : Hash(String, String) = {} of String => String) : String
  path = File.join(root, relative_path)
  Dir.mkdir_p(File.dirname(path))
  File.write(path, header + "\nputs 1\n")
  sidecars.each { |extension, contents| File.write(path.rchop(".cr") + extension, contents) }
  path
end
