# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # One finding of a run. +severity+ is +:error+ or +:note+.
    Problem = Data.define(:rule, :factory, :text, :severity, :detail) do
      # @param rule [String, Symbol] rule name
      # @param factory [String, Symbol] factory the finding belongs to
      # @param text [String] the headline
      # @param severity [Symbol] +:error+ or +:note+
      # @param detail [String, nil] extra line, such as the cascade tree
      def initialize(rule:, factory:, text:, severity: :error, detail: nil)
        super(rule: rule.to_s, factory: factory.to_s, text: text.to_s, severity: severity, detail: detail)
      end

      # @return [String] the headline
      def to_s
        text
      end

      # @return [Array<String>] the headline plus the detail line when present
      def lines
        detail ? [text, "  #{detail}"] : [text]
      end

      # @return [Hash{String => Object}] stable JSON-ready form
      def to_record
        { "factory" => factory, "rule" => rule, "severity" => severity.to_s, "message" => text, "detail" => detail }
      end
    end
  end
end
