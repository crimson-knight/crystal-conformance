module Conformance
  # The result of running a child process with a deadline.
  record ProcessResult, exit_code : Int32, stdout : String, stderr : String, seconds : Float64, timed_out : Bool

  # Runs one child process, captures its output, and kills it at the deadline.
  struct BoundedProcess
    def initialize(@command : String, @list_of_arguments : Array(String), @deadline : Time::Span,
                   @environment : Hash(String, String) = {} of String => String)
    end

    def perform : ProcessResult
      started_at = Time.instant
      process = Process.new(@command, @list_of_arguments, env: @environment,
        output: Process::Redirect::Pipe, error: Process::Redirect::Pipe)
      stderr_channel = Channel(String).new(1)
      finished_channel = Channel({String, String, Process::Status}).new(1)
      spawn { stderr_channel.send(process.error.gets_to_end) }
      # Both pipes are drained before `wait`, because `wait` closes them.
      spawn do
        captured_stdout = process.output.gets_to_end
        captured_stderr = stderr_channel.receive
        finished_channel.send({captured_stdout, captured_stderr, process.wait})
      end
      timed_out = false
      captured_stdout, captured_stderr, status = select
      when finished = finished_channel.receive
        finished
      when timeout(@deadline)
        timed_out = true
        process.terminate(graceful: false)
        finished_channel.receive
      end
      ProcessResult.new(
        exit_code: status.exit_code? || -1,
        stdout: captured_stdout,
        stderr: captured_stderr,
        seconds: (Time.instant - started_at).total_seconds,
        timed_out: timed_out,
      )
    end
  end
end
