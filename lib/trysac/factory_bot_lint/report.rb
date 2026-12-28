# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # The findings of one run, ordered by factory, rule and text so equal runs give equal bytes.
    class Report
      # @return [Array<Problem>] ordered findings
      attr_reader :problems
      # @return [Integer] number of factories created and checked
      attr_reader :checked

      # @param problems [Array<Problem>] findings in any order
      # @param checked [Integer] number of factories checked
      def initialize(problems:, checked: 0)
        @problems = problems.sort_by { |problem| [problem.factory, problem.rule, problem.text] }.freeze
        @checked = checked
        freeze
      end

      # @return [Array<Problem>] findings with severity +:error+
      def errors
        problems.select { |problem| problem.severity == :error }
      end

      # @return [Array<Problem>] findings with severity +:note+
      def notes
        problems.select { |problem| problem.severity == :note }
      end

      # @return [Boolean] true when there are no errors (notes do not fail a run)
      def ok?
        errors.empty?
      end

      # @return [Hash] JSON-ready form with a fixed key order
      def to_h
        {
          "checked" => checked, "errors" => errors.size, "notes" => notes.size,
          "problems" => problems.map(&:to_record)
        }
      end

      # @return [String] the report as JSON
      def to_json(*)
        to_h.to_json(*)
      end

      # @return [String] the human-readable report
      def to_s
        return "factory_bot:lint_plus: #{checked} factories checked, no problems" if problems.empty?

        summary = "factory_bot:lint_plus: #{checked} factories checked, #{errors.size} problems, #{notes.size} notes"
        (problems.flat_map(&:lines) + [summary]).join("\n")
      end
    end
  end
end
