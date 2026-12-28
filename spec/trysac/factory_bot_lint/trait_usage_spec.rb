# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/world"

RSpec.describe Trysac::FactoryBotLint::TraitUsage do
  let(:dir) { Dir.mktmpdir }
  let(:users_factory) do
    <<~RUBY
      # frozen_string_literal: true

      FactoryBot.define do
        factory :user do
          name { "Ann" }
          trait(:admin) { name { "Root" } }
          trait(:archived) { name { "Old" } }
        end
      end
    RUBY
  end

  before do
    FactoryBot.reload
    World.write(dir, "spec/factories/users.rb", users_factory)
  end

  after { FileUtils.remove_entry(dir) }

  def lint(**)
    Trysac::FactoryBotLint.run(root: dir, rules: [:unused_trait], **)
  end

  def texts(report)
    report.problems.map(&:to_s)
  end

  it "reports a trait no spec uses, from the syntax tree" do
    World.write(dir, "spec/models/user_spec.rb",
                "RSpec.describe User do\n  it(\"a\") { create(:user, :admin) }\nend\n")
    expect(texts(lint)).to eq(["unused trait user.archived app path spec/factories/users.rb:7"])
  end

  it "is not fooled by comments or strings that look like uses" do
    World.write(dir, "spec/models/user_spec.rb",
                "# create(:user, :archived)\nx = \"create(:user, :archived)\"\ncreate(:user, :admin)\n")
    expect(texts(lint)).to eq(["unused trait user.archived app path spec/factories/users.rb:7"])
  end

  it "turns the report into a note when a trait is chosen dynamically" do
    World.write(dir, "spec/models/user_spec.rb", "trait_name = :admin\ncreate(:user, trait_name)\n")
    report = lint
    expect(texts(report)).to include("possible unused trait user.archived app path spec/factories/users.rb:7")
    expect(report.problems.map(&:severity).uniq).to eq([:note])
    expect(report.ok?).to be(true)
  end

  it "marks every factory possible when the factory name is not a literal" do
    World.write(dir, "spec/models/user_spec.rb", "create(name)\n")
    expect(lint.problems.map(&:severity).uniq).to eq([:note])
  end

  it "understands list forms, receivers, option hashes and bare references" do
    World.write(dir, "spec/models/a_spec.rb",
                "n = 2\nFactoryBot.create_list(:user, n, :admin)\ncreate(:user, name: \"x\")\ncreate(name: \"y\")\n")
    World.write(dir, "spec/support/b.rb",
                "FactoryBot.define do\n  factory :post do\n    " \
                "association :author, factory: %i[user archived]\n  end\nend\n")
    expect(lint.problems).to be_empty
  end

  it "counts traits option arrays and bare references inside factories as uses" do
    World.write(dir, "spec/support/b.rb",
                "FactoryBot.define do\n  factory :user, traits: %i[admin] do\n    archived\n  end\nend\n")
    expect(lint.problems).to be_empty
  end

  it "does not count a trait of the same name used with another factory" do
    World.write(dir, "spec/models/a_spec.rb", "create(:post, :archived)\ncreate(:user, :admin)\n")
    expect(texts(lint)).to eq(["unused trait user.archived app path spec/factories/users.rb:7"])
  end

  it "does not count a call inside an attribute block as a trait use" do
    World.write(dir, "spec/support/b.rb",
                "FactoryBot.define do\n  factory :user do\n    admin\n    name { archived }\n  end\nend\n")
    expect(texts(lint)).to eq(["unused trait user.archived app path spec/factories/users.rb:7"])
  end

  it "counts a trait used with a child factory" do
    FactoryBot.define { factory(:user) { factory(:member) } }
    World.write(dir, "spec/models/a_spec.rb", "create(:member, :archived)\ncreate(:user, :admin)\n")
    expect(lint.problems).to be_empty
  end

  it "counts traits passed to an association, also through its factory option" do
    World.write(dir, "spec/support/b.rb",
                "FactoryBot.define do\n  factory :post do\n    association :user, :admin\n    " \
                "association :writer, :archived, factory: :user\n  end\nend\n")
    expect(lint.problems).to be_empty
  end

  it "counts a trait used through a factory alias or the top-level constant" do
    FactoryBot.define { factory(:user, aliases: [:author]) }
    World.write(dir, "spec/models/a_spec.rb", "create(:author, :archived)\n::FactoryBot.create(:user, :admin)\n")
    expect(lint.problems).to be_empty
  end

  it "honours only and tolerates missing paths and single files" do
    expect(lint(only: %w[post]).problems).to be_empty
    report = lint(spec_paths: ["spec/factories/users.rb", "missing"])
    expect(report.problems.size).to eq(2)
  end

  it "enforces the file count and file size limits" do
    World.write(dir, "spec/models/user_spec.rb", "create(:user)\n")
    expect { lint(max_files: 1) }.to raise_error(Trysac::FactoryBotLint::LimitError) { |e|
      expect(e.code).to eq("limit_exceeded")
    }
    expect { lint(max_file_bytes: 5) }.to raise_error(Trysac::FactoryBotLint::LimitError)
  end
end
