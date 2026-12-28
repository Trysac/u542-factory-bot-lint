# frozen_string_literal: true

# Namespace of the Trysac libraries.
module Trysac
  module FactoryBotLint
    # Immutable settings of one run.
    class Config
      # Every rule name, all enabled by default.
      ALL_RULES = %i[invalid cascade slow sequence unused_trait].freeze
      # The default clock: monotonic seconds as a Float.
      DEFAULT_CLOCK = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
      # Default value of every option.
      DEFAULTS = {
        max_records: 10, slow_ms: 100, clock: DEFAULT_CLOCK, spec_paths: %w[spec], only: nil, root: nil,
        rules: ALL_RULES, max_file_bytes: 1_000_000, max_files: 5_000
      }.freeze

      # @return [Integer] most records one factory may create
      attr_reader :max_records
      # @return [Numeric] slowest accepted creation time in milliseconds
      attr_reader :slow_ms
      # @return [#call] returns the current time in seconds
      attr_reader :clock
      # @return [Array<String>] files or directories scanned for trait uses
      attr_reader :spec_paths
      # @return [Array<String>, nil] factory names to check, nil for all
      attr_reader :only
      # @return [String] absolute directory the spec paths are relative to
      attr_reader :root
      # @return [Array<Symbol>] enabled rules
      attr_reader :rules
      # @return [Integer] largest file the scanner reads, in bytes
      attr_reader :max_file_bytes
      # @return [Integer] most files the scanner reads
      attr_reader :max_files

      # @param options [Hash] any key of {DEFAULTS}
      # @raise [ConfigError] when an option is unknown or invalid
      def initialize(**options)
        unknown = options.keys - DEFAULTS.keys
        raise ConfigError, "unknown options: #{unknown.join(", ")}" unless unknown.empty?

        values = DEFAULTS.merge(options)
        assign_limits(values)
        assign_selection(values)
        freeze
      end

      # @param name [Symbol] a rule name
      # @return [Boolean] whether the rule is enabled
      def rule?(name)
        @rules.include?(name)
      end

      # @param factory_name [String, Symbol] a factory name
      # @return [Boolean] whether the factory is checked
      def selected?(factory_name)
        @only.nil? || @only.include?(factory_name.to_s)
      end

      private

      def assign_limits(values)
        @max_records = bounded(:max_records, values[:max_records], 1)
        @slow_ms = bounded(:slow_ms, values[:slow_ms], 0)
        @max_file_bytes = bounded(:max_file_bytes, values[:max_file_bytes], 1)
        @max_files = bounded(:max_files, values[:max_files], 1)
        @clock = values[:clock]
        raise ConfigError, "clock must respond to call" unless @clock.respond_to?(:call)
      end

      def assign_selection(values)
        @spec_paths = names(:spec_paths, values[:spec_paths]).freeze
        @only = values[:only].nil? ? nil : names(:only, values[:only]).freeze
        @root = File.expand_path(values[:root] || Dir.pwd)
        @rules = rules_from(values[:rules]).freeze
      end

      def bounded(key, value, minimum)
        return value if value.is_a?(Numeric) && value >= minimum

        raise ConfigError, "#{key} must be a number >= #{minimum}"
      end

      def names(key, value)
        list = Array(value)
        raise ConfigError, "#{key} must be a list of strings" unless list.all? do |item|
          item.is_a?(String) || item.is_a?(Symbol)
        end

        list.map(&:to_s)
      end

      def rules_from(value)
        list = Array(value).map { |rule| rule.respond_to?(:to_sym) ? rule.to_sym : rule }
        unknown = list - ALL_RULES
        raise ConfigError, "unknown rules: #{unknown.join(", ")}" unless unknown.empty?

        list
      end
    end
  end
end
