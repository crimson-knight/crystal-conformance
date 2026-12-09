module Conformance
  # The thirteen language areas the suite covers. Each case lives under
  # `cases/<area>/`, where `<area>` is the member name in snake case.
  enum LanguageArea
    ControlFlow
    BlocksProcsClosures
    Exceptions
    TypesGenerics
    ModulesStructsClasses
    MacrosAnnotations
    Literals
    OperatorsPrecedence
    StringInterpolationHeredocs
    Concurrency
    LibFunC
    FormatterOutput
    SyntaxErrors

    # Returns the folder name of this area, for example `control_flow`.
    def folder_name : String
      to_s.underscore
    end

    # Returns the area whose folder name is *folder_name*, or `nil`.
    def self.from_folder_name?(folder_name : String) : LanguageArea?
      values.find { |area| area.folder_name == folder_name }
    end
  end

  # Where a case came from, recorded in its `# source:` header.
  enum CaseSource
    # Written by a person or an agent for a form in the catalog.
    Hand
    # Made by a grammar-driven generator under `generators/`.
    Grammar
    # Taken from an example in the Crystal book.
    Book
    # Converted from one of upstream Crystal's own spec files.
    UpstreamSpec

    # Returns the header spelling of this source, for example `upstream-spec`.
    def header_value : String
      to_s.underscore.tr("_", "-")
    end

    # Returns the source whose header spelling is *header_value*, or `nil`.
    def self.from_header_value?(header_value : String) : CaseSource?
      values.find { |source| source.header_value == header_value }
    end
  end
end
