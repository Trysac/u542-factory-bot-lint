# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/world"

RSpec.describe Trysac::FactoryBotLint::Runner do
  let(:dir) { Dir.mktmpdir }

  before { FactoryBot.reload }
  after { FileUtils.remove_entry(dir) }

  def lint(**)
    Trysac::FactoryBotLint.run(root: dir, clock: -> { 0.0 }, **)
  end

  def texts(report)
    report.problems.map(&:to_s)
  end

  it "reports an invalid factory and goes on with the others" do
    FactoryBot.define do
      factory :user do
        name { "Ann" }
      end
      factory :invoice do
        number { nil }
      end
    end
    expect(texts(lint)).to include("invalid user: Email can't be blank", "invalid invoice: Number can't be blank")
  end

  it "tests each trait alone" do
    FactoryBot.define do
      factory :user do
        sequence(:email) { |n| "u#{n}@example.test" }
        name { "Ann" }
        trait(:admin) { name { nil } }
      end
    end
    expect(texts(lint)).to eq(["invalid user+admin: Name can't be blank"])
  end

  it "counts the cascade and prints the tree" do
    World.define_fixture_factories
    report = lint(max_records: 3, only: %w[comment])
    expect(texts(report)).to eq(["cascade comment: 4 records"])
    detail = report.problems.first.detail
    expect(detail).to start_with("comment(").and end_with(")")
    expect(detail).to include("bare_post", "user", "account")
  end

  it "flags more records than max_records but not exactly max_records" do
    World.define_fixture_factories
    FactoryBot.define do
      factory :pair_comment, class: "Comment" do
        association :post, factory: :bare_post
        association :account
      end
    end
    cascade = texts(lint(max_records: 3, only: %w[comment pair_comment])).grep(/cascade/)
    expect(cascade).to eq(["cascade comment: 4 records"])
    expect(texts(lint(max_records: 4, only: %w[comment pair_comment]))).to be_empty
  end

  it "measures time with a replaceable clock" do
    FactoryBot.define do
      factory(:a_fast, class: "Invoice") { number { "A" } }
      factory(:b_mid, class: "Invoice") { number { "B" } }
      factory(:invoice) { number { "C" } }
    end
    readings = [0.0, 0.01, 1.0, 1.02, 2.0, 2.3]
    report = lint(clock: -> { readings.shift }, slow_ms: 100)
    expect(texts(report)).to eq(["slow invoice: 300 ms"])
  end

  def define_explosive
    FactoryBot.define do
      factory :explosive, class: "User" do
        sequence(:email) { |n| "e#{n}@example.test" }
        name { "Eve" }
        after(:create) { raise "boom" }
      end
    end
  end

  it "rolls every record back, also when a factory raises" do
    define_explosive
    report = lint
    expect(User.count).to eq(0)
    expect(texts(report)).to include("invalid explosive: RuntimeError: boom")
  end

  it "asks for a sequence when a static value hits a uniqueness validation" do
    FactoryBot.define do
      factory :user do
        email { "taken@example.test" }
        name { "Ann" }
      end
    end
    expect(texts(lint)).to eq(["use a sequence: user.email"])
    expect(User.count).to eq(0)
  end

  it "runs only the enabled rules" do
    FactoryBot.define do
      factory :user do
        email { "taken@example.test" }
        name { "Ann" }
      end
    end
    expect(lint(rules: [:invalid]).problems).to be_empty
    unused_only = lint(rules: [:unused_trait])
    expect(unused_only.checked).to eq(0)
  end

  it "real factories correct and wrong", :aggregate_failures do
    World.define_fixture_factories
    report = lint(max_records: 3)
    expect(texts(report)).to contain_exactly(
      "invalid bad_user: Email can't be blank", "invalid bad_invoice: RuntimeError: boom",
      "use a sequence: static_user.email", "cascade comment: 4 records"
    )
    expect(report.checked).to eq(8)
    expect(report.ok?).to be(false)
    expect(report.to_s + report.to_json).not_to include("build_stubbed")
    expect([Account, User, Post, Comment, Invoice].sum(&:count)).to eq(0)
  end

  it "orders JSON by factory and rule and repeats byte for byte with a fixed clock" do
    World.define_fixture_factories
    first = lint(max_records: 3).to_json
    second = lint(max_records: 3).to_json
    expect(first).to eq(second)
    keys = JSON.parse(first)["problems"].map { |problem| [problem["factory"], problem["rule"]] }
    expect(keys).to eq(keys.sort)
  end

  it "fails with a typed error when Active Record is not loaded" do
    hide_const("ActiveRecord")
    expect { lint }.to raise_error(Trysac::FactoryBotLint::EnvironmentError) { |error|
      expect(error.code).to eq("environment_missing")
    }
  end

  it "accepts a ready Config and rejects a Config mixed with options" do
    config = Trysac::FactoryBotLint::Config.new(root: dir, rules: [:unused_trait])
    expect(Trysac::FactoryBotLint.run(config).problems).to be_empty
    expect { Trysac::FactoryBotLint.run(config, slow_ms: 1) }.to raise_error(Trysac::FactoryBotLint::ConfigError)
    expect { Trysac::FactoryBotLint.run(5) }.to raise_error(Trysac::FactoryBotLint::ConfigError)
  end
end
