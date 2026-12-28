# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rbconfig"
require "rake"
require_relative "../../support/world"

RSpec.describe Trysac::FactoryBotLint::RakeTask do
  let(:dir) { Dir.mktmpdir }

  before { FactoryBot.reload }

  after do
    Rake::Task.clear
    FileUtils.remove_entry(dir)
  end

  def run_rake(options)
    rakefile = <<~RUBY
      require #{World::PATH.inspect}
      World.define_fixture_factories
      Trysac::FactoryBotLint::RakeTask.new(#{options})
    RUBY
    World.write(dir, "Rakefile", rakefile)
    script = 'require "rake"; Rake.application.run(ARGV)'
    Open3.capture3(RbConfig.ruby, "-I", World::LIB, "-e", script, "--", "-f", File.join(dir, "Rakefile"),
                   "factory_bot:lint_plus", chdir: dir)
  end

  it "ends with code 1 and prints the report in a separate process when there are problems" do
    out, _err, status = run_rake("root: #{dir.inspect}, max_records: 3, slow_ms: 60_000")
    expect(status.exitstatus).to eq(1)
    expect(out).to include("invalid bad_user: Email can't be blank", "cascade comment: 4 records")
  end

  it "ends with code 0 in a separate process when everything is fine" do
    out, _err, status = run_rake("root: #{dir.inspect}, only: %w[account user invoice bare_post], slow_ms: 60_000")
    expect(status.exitstatus).to eq(0)
    expect(out).to include("no problems")
  end

  it "defines the task and exits with 1 in process" do
    World.define_fixture_factories
    described_class.new(root: dir, max_records: 3, slow_ms: 60_000)
    expect(Rake::Task.task_defined?("factory_bot:lint_plus")).to be(true)
    status = nil
    expect do
      Rake::Task["factory_bot:lint_plus"].invoke
    rescue SystemExit => e
      status = e.status
    end.to output(/invalid bad_user/).to_stdout
    expect(status).to eq(1)
  end
end
