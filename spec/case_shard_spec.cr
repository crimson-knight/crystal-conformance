require "./spec_helper"

describe Conformance::CaseShard do
  describe ".parse" do
    it "reads I/N" do
      shard = Conformance::CaseShard.parse("2/4")
      shard.shard_number.should eq(2)
      shard.shard_count.should eq(4)
      shard.to_s.should eq("2/4")
    end

    it "raises Conformance::Error on malformed or out-of-range text" do
      {"2", "a/4", "2/b", "0/4", "5/4", "1/0", "-1/4", ""}.each do |text|
        expect_raises(Conformance::Error) { Conformance::CaseShard.parse(text) }
      end
    end
  end

  describe "#includes?" do
    it "puts a case in the same shard on every run and machine" do
      Conformance::CaseShard.parse("2/4").includes?("control_flow/if/basic").should be_true
      Conformance::CaseShard.parse("4/4").includes?("control_flow/while/trailing_while_rejected").should be_true
      Conformance::CaseShard.parse("3/4").includes?("literals/integers/suffixes").should be_true
    end

    it "gives the whole suite to shard 1/1" do
      Conformance::CaseShard.whole_suite.includes?("any/case/id").should be_true
    end
  end

  describe "#select_cases" do
    it "splits the cases into disjoint shards that together hold every case once" do
      list_of_cases = Conformance::ConformanceCase.list_under(CASE_ROOT)
      list_of_shards = (1..4).map { |number| Conformance::CaseShard.new(number, 4).select_cases(list_of_cases) }
      list_of_shard_ids = list_of_shards.flat_map(&.map(&.case_id))
      list_of_shard_ids.sort.should eq(list_of_cases.map(&.case_id).sort)
      list_of_shard_ids.uniq.size.should eq(list_of_shard_ids.size)
      list_of_shards.each(&.should_not(be_empty))
    end

    it "keeps every other case in its shard when a case is added" do
      list_of_cases = Conformance::ConformanceCase.list_under(CASE_ROOT)
      added = list_of_cases.first
      extra = Conformance::ConformanceCase.new(case_id: "control_flow/zz/added", source_path: added.source_path,
        kind: added.kind, source: added.source, area: added.area, upstream_expectation: added.upstream_expectation)
      shard = Conformance::CaseShard.parse("3/4")
      before = shard.select_cases(list_of_cases).map(&.case_id)
      after = shard.select_cases(list_of_cases + [extra]).map(&.case_id) - [extra.case_id]
      after.should eq(before)
    end
  end
end
