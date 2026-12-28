# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Report ordering properties" do
  def random_problems(random)
    rules = %w[cascade invalid sequence slow unused_trait]
    Array.new(30) do |index|
      Trysac::FactoryBotLint::Problem.new(
        rule: rules[random.rand(rules.size)], factory: "f#{random.rand(6)}", text: "text #{index}"
      )
    end
  end

  it "gives identical bytes whatever the order of the problems" do
    random = Random.new(42)
    problems = random_problems(random)
    expected = Trysac::FactoryBotLint::Report.new(problems: problems, checked: 6).to_json
    25.times do
      shuffled = problems.shuffle(random: random)
      expect(Trysac::FactoryBotLint::Report.new(problems: shuffled, checked: 6).to_json).to eq(expected)
    end
  end
end
