# frozen_string_literal: true

# Factory-owned file: agents must not edit it. The gem's runtime dependencies are added by
# `ruby scripts/add_dependency.rb`; its version lives in lib/trysac/factory_bot_lint/version.rb (the release manager).
#
# The version is read from the file, not required: Bundler evaluates this gemspec before SimpleCov starts, and a
# required version.rb would count as uncovered. The optional carriage return keeps the match on a CRLF checkout.
Gem::Specification.new do |spec|
  spec.name = "u542-factory-bot-lint"
  spec.version = File.read(File.join(__dir__, "lib/trysac/factory_bot_lint/version.rb"))[/^\s*VERSION = "([^"]+)"\r?$/,
                                                                                         1]
  spec.authors = ["Miguel Gomez"]
  spec.summary = <<~SUMMARY.strip
    Checks FactoryBot factories: invalid ones, unneeded database writes, slow factories, unused traits and cascades of associations
  SUMMARY
  # `gem build --strict` (the lint gate) warns when the description repeats the summary.
  spec.description = "#{spec.summary} A Ruby library built by the Trysac software factory."
  spec.homepage = "https://github.com/Trysac/u542-factory-bot-lint"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0"

  spec.metadata["source_code_uri"] = "https://github.com/Trysac/u542-factory-bot-lint"
  spec.metadata["changelog_uri"] = "https://github.com/Trysac/u542-factory-bot-lint/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "CHANGELOG.md", "LICENSE", "README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "factory_bot", ">=6.5", "<7"

  spec.add_dependency "rake", ">=13", "<14"

  spec.add_dependency "prism", ">=1.4", "<3"
end
