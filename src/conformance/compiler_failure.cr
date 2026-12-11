module Conformance
  # Where and why a compiler rejected a program, read from a build run with
  # `--stats`.
  #
  # With `--stats` the compiler prints each phase's name to stdout as the phase
  # starts and its timing when it ends; when a phase fails, its name is the
  # last one printed, followed by a carriage return. That phase is the kind of
  # reason for the failure, and it stays put when the message is reworded.
  # The location comes from the `In <file>:<line>:<column>` line nearest the
  # `Error:` line.
  record CompilerFailure,
    phase : String,
    location : String,
    message : String do
    # Reads the failure from the output of a build of *program_path*.
    def self.read(compiled : ProcessResult, program_path : String) : CompilerFailure
      # stdout ends in the stats line without a newline, so join with one.
      combined_output = compiled.stdout + "\n" + compiled.stderr
      new(
        phase: phase_from_stats(compiled.stdout),
        location: location_from(combined_output, program_path),
        message: message_from(combined_output),
      )
    end

    # Returns the slug of the last phase the stats output names, for example
    # `parse` or `semantic-main`, or an empty string when none is named.
    def self.phase_from_stats(stats_output : String) : String
      last_line = stats_output.split('\n').reverse.find { |line| !line.blank? } || ""
      phase_name = last_line.split('\r').first.strip.rchop(":")
      phase_name = phase_name.partition(":").first if phase_name.includes?(':')
      phase_name.downcase.gsub(/[^a-z0-9]+/, "-").strip('-')
    end

    # Returns the line number when the error is in *program_path*, a path
    # under the standard library's `src/` folder with its line otherwise, or an
    # empty string when the output names no location.
    def self.location_from(output : String, program_path : String) : String
      list_of_lines = output.lines
      error_index = list_of_lines.index(&.starts_with?("Error:")) || list_of_lines.size
      location_line = list_of_lines[0, error_index].reverse.find(&.starts_with?("In "))
      return "" unless location_line
      matched = location_line.match(/\AIn (.+):(\d+):\d+\s*\z/)
      return location_line.lchop("In ").strip unless matched
      file_path, line_number = matched[1], matched[2]
      if File.basename(file_path) == File.basename(program_path)
        line_number
      else
        source_index = file_path.rindex("/src/")
        relative_path = source_index ? file_path[(source_index + 1)..] : file_path
        "#{relative_path}:#{line_number}"
      end
    end

    # Returns the first `Error:` line, or the first non-blank line when there is none.
    def self.message_from(output : String) : String
      list_of_lines = output.lines.reject { |line| line.blank? || line.includes?('\r') }
      message_line = list_of_lines.find(&.starts_with?("Error:")) || list_of_lines.first?
      (message_line || "").strip
    end
  end
end
