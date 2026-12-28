# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Executes the enabled rules of a {Config} and builds a {Report}.
    class Runner
      include RunnerSupport

      # Rules that create the records of every factory.
      PER_FACTORY_RULES = %i[invalid cascade slow sequence].freeze
      # Result of creating one factory once.
      Outcome = Data.define(:error, :ms, :tracker)

      # @param config [Config] the run settings
      def initialize(config)
        @config = config
        @problems = []
      end

      # @return [Report] the findings
      # @raise [EnvironmentError] when Active Record is not loaded
      def call
        factories = PER_FACTORY_RULES.any? { |rule| @config.rule?(rule) } ? selected_factories : []
        factories.each { |factory| check_factory(factory) }
        check_unused_traits if @config.rule?(:unused_trait)
        Report.new(problems: @problems, checked: factories.size)
      end

      private

      def selected_factories
        unless defined?(::ActiveRecord::Base)
          raise EnvironmentError, "ActiveRecord is required to create records; require it before running"
        end

        chosen = FactoryBot.factories.select { |factory| @config.selected?(factory.name) }
        chosen.sort_by { |factory| factory.name.to_s }
      end

      def check_factory(factory)
        name = factory.name.to_s
        outcome = run_measured(factory)
        if outcome.error
          add(:invalid, name, "invalid #{name}: #{describe(outcome.error)}")
        else
          report_outcome(name, outcome)
          report_sequence(factory, name)
        end
        check_traits(factory, name)
      end

      def run_measured(factory)
        tracker = Tracker.new
        error = nil
        ms = 0
        rolled_back do
          ActiveSupport::Notifications.subscribed(tracker, "factory_bot.run_factory") do
            error, ms = timed_create(factory.name)
          end
        end
        Outcome.new(error: error, ms: ms, tracker: tracker)
      end

      def report_outcome(name, outcome)
        count = outcome.tracker.count
        if count > @config.max_records
          add(:cascade, name, "cascade #{name}: #{count} records",
              detail: outcome.tracker.tree)
        end
        add(:slow, name, "slow #{name}: #{outcome.ms} ms") if outcome.ms > @config.slow_ms
      end

      def report_sequence(factory, name)
        return unless @config.rule?(:sequence)

        taken_attributes(factory).each { |attribute| add(:sequence, name, "use a sequence: #{name}.#{attribute}") }
      end

      def check_traits(factory, name)
        factory.definition.defined_traits.map { |trait| trait.name.to_s }.sort.each do |trait|
          error = rolled_back { create_capturing(factory.name, trait.to_sym) }
          add(:invalid, name, "invalid #{name}+#{trait}: #{describe(error)}") if error
        end
      end

      def check_unused_traits
        usage = TraitUsage.scan(@config)
        usage.definitions.sort_by { |d| [d.factory, d.name, d.location] }.each do |definition|
          next unless @config.selected?(definition.factory)
          next if usage.used?(definition.name, related_factories(definition.factory))

          report_unused(definition, usage.dynamic?(definition.factory))
        end
      end

      def report_unused(definition, possible)
        text = "unused trait #{definition.factory}.#{definition.name} app path #{definition.location}"
        if possible
          add(:unused_trait, definition.factory, "possible #{text}",
              severity: :note, detail: "dynamic trait use found in specs")
        else
          add(:unused_trait, definition.factory, text)
        end
      end

      def add(rule, factory, text, **extra)
        return unless @config.rule?(rule)

        @problems << Problem.new(rule: rule, factory: factory, text: text, **extra)
      end
    end
  end
end
