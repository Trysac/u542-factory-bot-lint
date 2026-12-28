# frozen_string_literal: true

require "json"
require "factory_bot"
require "prism"
require "trysac/factory_bot_lint/version"
require "trysac/factory_bot_lint/error"
require "trysac/factory_bot_lint/config"
require "trysac/factory_bot_lint/problem"
require "trysac/factory_bot_lint/report"
require "trysac/factory_bot_lint/tracker"
require "trysac/factory_bot_lint/node_helpers"
require "trysac/factory_bot_lint/trait_scanner"
require "trysac/factory_bot_lint/trait_usage"
require "trysac/factory_bot_lint/runner_support"
require "trysac/factory_bot_lint/runner"

module Trysac
  # Checks FactoryBot factories: invalid ones, record cascades, slow factories, unused traits and
  # static values in uniquely validated columns. Tested with Active Record on SQLite only.
  module FactoryBotLint
    autoload :RakeTask, "trysac/factory_bot_lint/rake_task"

    # Runs every enabled rule against the registered factories.
    #
    # @param config [Config, nil] a ready configuration; do not combine with options
    # @param options [Hash] options for {Config}
    # @return [Report] the findings
    # @raise [ConfigError] when the options are invalid
    # @raise [EnvironmentError] when Active Record is not loaded
    def self.run(config = nil, **options)
      raise ConfigError, "pass a Config or options, not both" if config && !options.empty?
      raise ConfigError, "config must be a Config" unless config.nil? || config.is_a?(Config)

      Runner.new(config || Config.new(**options)).call
    end
  end
end
