# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::FactoryBotLint::Report do
  let(:problem_class) { Trysac::FactoryBotLint::Problem }

  it "says so when there are no problems" do
    report = described_class.new(problems: [], checked: 3)
    expect(report.to_s).to eq("factory_bot:lint_plus: 3 factories checked, no problems")
    expect(report.ok?).to be(true)
  end

  it "orders problems and prints details", :aggregate_failures do
    later = problem_class.new(rule: "slow", factory: "b", text: "slow b: 300 ms")
    first = problem_class.new(rule: "cascade", factory: "a", text: "cascade a: 4 records", detail: "a(b)")
    note = problem_class.new(rule: "unused_trait", factory: "c", text: "possible x", severity: :note)
    report = described_class.new(problems: [later, note, first], checked: 3)
    expect(report.problems).to eq([first, later, note])
    expect(report.errors.size).to eq(2)
    expect(report.notes).to eq([note])
    expect(report.to_s).to include("cascade a: 4 records\n  a(b)\nslow b: 300 ms")
    expect(report.ok?).to be(false)
  end

  it "Report#to_json renders JSON with fixed keys" do
    report = described_class.new(problems: [problem_class.new(rule: :slow, factory: :b, text: "t")], checked: 1)
    parsed = JSON.parse(report.to_json)
    expect(parsed.keys).to eq(%w[checked errors notes problems])
    expect(parsed["problems"].first).to eq(
      "factory" => "b", "rule" => "slow", "severity" => "error", "message" => "t", "detail" => nil
    )
    expect(JSON.generate(report)).to eq(report.to_json)
  end
end
