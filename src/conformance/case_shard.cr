require "digest/crc32"

module Conformance
  # One of N stable slices of the suite, written `I/N` with I counted from 1.
  #
  # A case belongs to the shard chosen by the CRC-32 of its case id, so a case
  # stays in the same shard when other cases are added or removed, and every
  # machine splits the suite the same way.
  #
  # ```
  # shard = Conformance::CaseShard.parse("2/4")
  # shard.includes?("control_flow/if/basic") # => true or false, the same every run
  # ```
  struct CaseShard
    getter shard_number : Int32
    getter shard_count : Int32

    def initialize(@shard_number : Int32, @shard_count : Int32)
      unless 1 <= @shard_count && 1 <= @shard_number <= @shard_count
        raise Error.new("shard #{@shard_number}/#{@shard_count} is out of range; use I/N with 1 <= I <= N")
      end
    end

    # The shard that holds every case.
    def self.whole_suite : CaseShard
      new(1, 1)
    end

    # Reads `I/N`, raising `Conformance::Error` on any other text.
    def self.parse(text : String) : CaseShard
      number_text, separator, count_text = text.partition('/')
      shard_number = number_text.to_i?
      shard_count = count_text.to_i?
      if separator.empty? || shard_number.nil? || shard_count.nil?
        raise Error.new("--shard expects I/N, for example 2/4, not #{text.inspect}")
      end
      new(shard_number, shard_count)
    end

    # Returns whether the case with *case_id* belongs to this shard.
    def includes?(case_id : String) : Bool
      Digest::CRC32.checksum(case_id) % @shard_count == @shard_number - 1
    end

    # Returns the cases of *list_of_cases* that belong to this shard, in order.
    def select_cases(list_of_cases : Array(ConformanceCase)) : Array(ConformanceCase)
      list_of_cases.select { |conformance_case| includes?(conformance_case.case_id) }
    end

    def to_s(io : IO) : Nil
      io << @shard_number << '/' << @shard_count
    end
  end
end
