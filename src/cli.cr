require "./conformance"

# A copy of this executable started by RunProcessWithDeadline becomes the
# command it was asked to run, in a process group of its own.
Conformance::StartInOwnProcessGroup.exec_if_requested

exit Conformance::CommandLine.main(ARGV)
