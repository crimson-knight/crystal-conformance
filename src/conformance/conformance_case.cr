module Conformance
  # One conformance case: a Crystal program plus its expected result.
  #
  # The header is the leading block of `# key: value` comment lines. The
  # expected stdout of a `run` case sits beside the program in `<name>.stdout`,
  # and a case that records a deliberate crystal-alpha divergence keeps the
  # alpha result in `<name>.alpha.stdout` and `alpha-` header overrides.
  struct ConformanceCase
    # Every header key a case may carry; any other key is a typo and an error.
    LIST_OF_KNOWN_HEADER_KEYS = %w[
      conformance-case kind source area origin confirmed changed-in alpha-diverges
      exit stderr-contains error-line error-phase upstream-error
      alpha-exit alpha-stderr-contains alpha-error-line alpha-error-phase
    ]

    # A process exit code is one byte.
    EXIT_CODE_RANGE = 0..255
    # Lines count from 1, the first line of the case file.
    ERROR_LINE_RANGE = 1..Int32::MAX

    getter case_id : String
    getter source_path : String
    getter kind : CaseKind
    getter source : CaseSource
    getter area : LanguageArea
    getter origin : String?
    getter list_of_confirmed_releases : Array(String)
    getter changed_in_release : String?
    # The decision record that explains why crystal-alpha differs, if it does.
    getter alpha_divergence_decision : String?
    getter upstream_expectation : CaseExpectation
    getter alpha_expectation : CaseExpectation

    def initialize(@case_id, @source_path, @kind, @source, @area, @upstream_expectation,
                   @alpha_expectation = upstream_expectation, @origin = nil,
                   @list_of_confirmed_releases = [] of String, @changed_in_release = nil,
                   @alpha_divergence_decision = nil)
    end

    # Returns the expectation a compiler judged by *expectation_set* must meet.
    def expectation_for(expectation_set : ExpectationSet) : CaseExpectation
      expectation_set.alpha? ? @alpha_expectation : @upstream_expectation
    end

    # Returns whether crystal-alpha is held to its own expectation for this case.
    def diverges_on_alpha? : Bool
      !@alpha_divergence_decision.nil?
    end

    # Reads the case at *source_path*, raising `Conformance::Error` when its
    # header is incomplete or names an unknown key, kind, source, or area.
    def self.from_file(source_path : String) : ConformanceCase
      header = read_header(source_path)
      case_id = required(header, "conformance-case", source_path)
      kind_text = required(header, "kind", source_path)
      kind = CaseKind.parse?(kind_text) || raise Error.new("#{source_path}: unknown kind #{kind_text.inspect}")
      source_text = required(header, "source", source_path)
      source = CaseSource.from_header_value?(source_text) || raise Error.new("#{source_path}: unknown source #{source_text.inspect}")
      area_text = required(header, "area", source_path)
      area = LanguageArea.from_folder_name?(area_text) || raise Error.new("#{source_path}: unknown area #{area_text.inspect}")
      unless case_id.starts_with?("#{area.folder_name}/")
        raise Error.new("#{source_path}: case #{case_id} does not sit under its area #{area.folder_name}")
      end
      list_of_confirmed_releases = required(header, "confirmed", source_path).split(',', remove_empty: true).map(&.strip)

      program_stem = source_path.rchop(".cr")
      upstream_expectation = read_expectation(header, "", kind, program_stem + ".stdout", nil, source_path)
      alpha_divergence_decision = header["alpha-diverges"]?
      alpha_stdout_path = program_stem + ".alpha.stdout"
      has_alpha_override = File.exists?(alpha_stdout_path) ||
                           header.keys.any? { |key| key.starts_with?("alpha-") && key != "alpha-diverges" }
      if has_alpha_override && alpha_divergence_decision.nil?
        raise Error.new("#{source_path}: alpha overrides need an alpha-diverges header naming the decision")
      end
      if alpha_divergence_decision && !has_alpha_override
        raise Error.new("#{source_path}: alpha-diverges is set but no alpha expectation differs")
      end
      alpha_expectation = if alpha_divergence_decision
                            read_expectation(header, "alpha-", kind, alpha_stdout_path, upstream_expectation, source_path)
                          else
                            upstream_expectation
                          end

      new(
        case_id: case_id,
        source_path: source_path,
        kind: kind,
        source: source,
        area: area,
        upstream_expectation: upstream_expectation,
        alpha_expectation: alpha_expectation,
        origin: header["origin"]?,
        list_of_confirmed_releases: list_of_confirmed_releases,
        changed_in_release: header["changed-in"]?,
        alpha_divergence_decision: alpha_divergence_decision,
      )
    end

    # Lists every case under *root*, sorted by case id so runs are
    # reproducible. Each case id must equal its path under *root*.
    def self.list_under(root : String) : Array(ConformanceCase)
      list_of_cases = Dir.glob(File.join(root, "**", "*.cr")).map do |path|
        conformance_case = from_file(path)
        id_from_path = Path[path].relative_to(root).to_s.rchop(".cr")
        unless conformance_case.case_id == id_from_path
          raise Error.new("#{path}: header names case #{conformance_case.case_id}, its path says #{id_from_path}")
        end
        conformance_case
      end
      list_of_cases.sort_by!(&.case_id)
    end

    # Reads the plain expectation (*prefix* empty) or its `alpha-` override,
    # which falls back to *fallback* for every field it does not override.
    private def self.read_expectation(header : Hash(String, String), prefix : String, kind : CaseKind,
                                      stdout_path : String, fallback : CaseExpectation?,
                                      source_path : String) : CaseExpectation
      base = fallback || CaseExpectation.new
      expected_stdout = File.exists?(stdout_path) ? File.read(stdout_path) : base.expected_stdout
      exit_text = header["#{prefix}exit"]?
      expected_exit_code = exit_text ? integer_in(EXIT_CODE_RANGE, exit_text, "#{prefix}exit", source_path) : base.expected_exit_code
      line_text = header["#{prefix}error-line"]?
      error_line = line_text ? integer_in(ERROR_LINE_RANGE, line_text, "#{prefix}error-line", source_path) : base.error_line
      error_phase = header["#{prefix}error-phase"]? || base.error_phase
      if kind.compile_error? && (error_line.nil? || error_phase.nil?)
        raise Error.new("#{source_path}: a compile_error case needs error-line and error-phase")
      end
      CaseExpectation.new(
        expected_stdout: expected_stdout,
        expected_exit_code: expected_exit_code,
        stderr_contains: header["#{prefix}stderr-contains"]? || base.stderr_contains,
        error_line: error_line,
        error_phase: error_phase,
      )
    end

    private def self.required(header : Hash(String, String), key : String, source_path : String) : String
      value = header[key]?
      raise Error.new("#{source_path}: header lacks #{key}") if value.nil? || value.empty?
      value
    end

    # Reads a whole number in *range*, raising `Conformance::Error` on other
    # text or on a number outside the range.
    private def self.integer_in(range : Range(Int32, Int32), text : String, key : String, source_path : String) : Int32
      number = text.to_i? || raise Error.new("#{source_path}: #{key} is not a whole number: #{text.inspect}")
      unless range.includes?(number)
        raise Error.new("#{source_path}: #{key} must be from #{range.begin} to #{range.end}, not #{number}")
      end
      number
    end

    private def self.read_header(source_path : String) : Hash(String, String)
      header = {} of String => String
      File.each_line(source_path) do |line|
        break unless line.starts_with?("# ")
        key, separator, value = line.lchop("# ").partition(": ")
        next if separator.empty?
        unless LIST_OF_KNOWN_HEADER_KEYS.includes?(key)
          raise Error.new("#{source_path}: unknown header key #{key.inspect}")
        end
        header[key] = value.strip
      end
      header
    end
  end
end
