module Conformance
  # The result of running a child process with a deadline.
  record ProcessResult, exit_code : Int32, stdout : String, stderr : String, seconds : Float64, timed_out : Bool

  # Binds the one C function the standard library leaves out.
  lib LibProcessGroup
    fun setpgid(pid : LibC::PidT, pgid : LibC::PidT) : LibC::Int
  end

  # Starts a command as the leader of a new process group, so everything it
  # starts can be stopped together.
  #
  # The harness starts a copy of its own executable with
  # `ARGUMENT` as the first argument; that copy calls
  # `exec_if_requested`, which moves into a group of its own and replaces
  # itself with the command. The command keeps the copy's process id, so that
  # id is also the group id.
  module StartInOwnProcessGroup
    ARGUMENT = "--conformance-exec-in-own-process-group"

    # Returns the executable and arguments that run *command* with
    # *list_of_arguments* in a process group of its own.
    def self.command_line_for(command : String, list_of_arguments : Array(String)) : {String, Array(String)}
      executable_path = Process.executable_path || raise Error.new("cannot find the harness's own executable")
      # A relative path is made absolute here, where it was meant relative to.
      command_path = command.includes?('/') ? File.expand_path(command) : command
      {executable_path, [ARGUMENT, command_path] + list_of_arguments}
    end

    # Replaces this process with the command named after `ARGUMENT`, in a new
    # process group, when *arguments* start with `ARGUMENT`; returns otherwise.
    # Every executable that uses `RunProcessWithDeadline` calls this first.
    def self.exec_if_requested(arguments : Array(String) = ARGV) : Nil
      return unless arguments.first? == ARGUMENT
      command = arguments[1]? || abort("#{ARGUMENT} needs a command")
      LibProcessGroup.setpgid(0, 0)
      Process.exec(command, arguments[2..])
    end
  end

  # Runs one child process in its own process group, captures its output, and
  # at the deadline kills the whole group, so a program that leaves children
  # behind still finishes on time.
  struct RunProcessWithDeadline
    # How long to wait for the output pipes to close after the group is killed.
    DRAIN_DEADLINE = 5.seconds

    def initialize(@command : String, @list_of_arguments : Array(String), @deadline : Time::Span,
                   @environment : Hash(String, String) = {} of String => String)
    end

    # Runs the command and returns its exit code, output, duration, and
    # whether the deadline stopped it.
    def perform : ProcessResult
      started_at = Time.instant
      executable_path, list_of_arguments = StartInOwnProcessGroup.command_line_for(@command, @list_of_arguments)
      process = Process.new(executable_path, list_of_arguments, env: @environment,
        output: Process::Redirect::Pipe, error: Process::Redirect::Pipe)
      stderr_channel = Channel(String).new(1)
      finished_channel = Channel({String, String, Process::Status}).new(1)
      spawn { stderr_channel.send(read_to_end(process.error)) }
      # Both pipes are drained before `wait`, because `wait` closes them.
      spawn do
        captured_stdout = read_to_end(process.output)
        captured_stderr = stderr_channel.receive
        finished_channel.send({captured_stdout, captured_stderr, process.wait})
      end
      timed_out = false
      finished = select
      when result = finished_channel.receive
        result
      when timeout(@deadline)
        timed_out = true
        kill_group(process.pid)
        drained_or_closed(process, finished_channel)
      end
      # Children the command left running die with the group.
      kill_group(process.pid)
      captured_stdout, captured_stderr, status = finished
      ProcessResult.new(
        exit_code: status.try(&.exit_code?) || -1,
        stdout: captured_stdout,
        stderr: captured_stderr,
        seconds: (Time.instant - started_at).total_seconds,
        timed_out: timed_out,
      )
    end

    # Waits for the readers to finish after the kill; if the pipes are still
    # open, closes them so the harness always returns.
    private def drained_or_closed(process : Process, finished_channel : Channel({String, String, Process::Status})) : {String, String, Process::Status?}
      select
      when result = finished_channel.receive
        result
      when timeout(DRAIN_DEADLINE)
        process.output.close
        process.error.close
        {"", "", nil}
      end
    end

    private def read_to_end(io : IO) : String
      io.gets_to_end
    rescue IO::Error
      ""
    end

    private def kill_group(process_id : Int64) : Nil
      Process.signal(Signal::KILL, -process_id.to_i32)
    rescue RuntimeError
      # The group is already gone.
    end
  end
end
