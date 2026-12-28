# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::FactoryBotLint::Config do
  it "has documented defaults", :aggregate_failures do
    config = described_class.new
    expect(config.max_records).to eq(10)
    expect(config.slow_ms).to eq(100)
    expect(config.rules).to eq(described_class::ALL_RULES)
    expect(config.only).to be_nil
    expect(config.clock.call).to be_a(Float)
    expect(config).to be_frozen
  end

  it "normalizes names and answers rule and selection questions", :aggregate_failures do
    config = described_class.new(only: [:user], rules: %w[invalid], root: ".")
    expect(config.selected?("user")).to be(true)
    expect(config.selected?(:post)).to be(false)
    expect(config.rule?(:invalid)).to be(true)
    expect(config.rule?(:slow)).to be(false)
    expect(described_class.new.selected?(:anything)).to be(true)
  end

  [
    { max_records: 0 }, { slow_ms: -1 }, { clock: 5 }, { spec_paths: [1] }, { only: [1] },
    { rules: [:nope] }, { rules: [5] }, { unknown: 1 }, { max_files: 0 }, { max_file_bytes: "x" }
  ].each do |options|
    it "rejects #{options}" do
      expect { described_class.new(**options) }.to raise_error(Trysac::FactoryBotLint::ConfigError) { |error|
        expect(error.code).to eq("invalid_config")
        expect(error.message.length).to be <= 200
      }
    end
  end

  it "gives the base error a stable code and cuts long messages" do
    error = Trysac::FactoryBotLint::Error.new("x" * 500)
    expect(error.code).to eq("error")
    expect(error.message.length).to eq(200)
    expect(Trysac::FactoryBotLint::Error.new.message).to eq("factory_bot_lint error")
  end
end
