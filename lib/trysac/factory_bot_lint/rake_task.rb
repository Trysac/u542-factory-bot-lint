# frozen_string_literal: true

require "rake"

module Trysac
  module FactoryBotLint
    # Defines the Rake task +factory_bot:lint_plus+, which prints the report and exits with 1 on problems.
    class RakeTask
      include Rake::DSL

      # @param options [Hash] options for {Config}
      def initialize(**options)
        @options = options
        define
      end

      # Runs the lint and exits with 1 when there are problems.
      def self.execute(options)
        Rake::Task[:environment].invoke if Rake::Task.task_defined?(:environment)
        FactoryBot.find_definitions if FactoryBot.factories.none?
        report = Trysac::FactoryBotLint.run(**options)
        $stdout.puts report
        exit(1) unless report.ok?
      end

      private

      def define
        options = @options
        namespace :factory_bot do
          desc "Lint factories: invalid ones, cascades, slow factories, unused traits, static unique values"
          task(:lint_plus) { RakeTask.execute(options) }
        end
      end
    end
  end
end
