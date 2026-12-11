require "../src/conformance"

# A copy of the spec binary started by RunProcessWithDeadline becomes the
# command it was asked to run, in a process group of its own. This runs
# before `require "spec"`, which reads the command line as spec options.
Conformance::StartInOwnProcessGroup.exec_if_requested

require "spec"
require "file_utils"

# The compiler the judging specs build their cases with.
SPEC_COMPILER = ENV["CONFORMANCE_SPEC_COMPILER"]? || Process.find_executable("crystal-alpha") ||
                abort("set CONFORMANCE_SPEC_COMPILER to a Crystal compiler")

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
# any sidecar files given as extension => contents. The program body starts
# on the line after the header.
def write_case(root : String, relative_path : String, header : String,
               sidecars : Hash(String, String) = {} of String => String, body : String = "puts 1") : String
  path = File.join(root, relative_path)
  Dir.mkdir_p(File.dirname(path))
  File.write(path, header + "\n" + body + "\n")
  sidecars.each { |extension, contents| File.write(path.rchop(".cr") + extension, contents) }
  path
end
