# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Questions {TraitScanner} asks about single syntax tree nodes.
    module NodeHelpers
      private

      def bare_call?(call)
        call.is_a?(Prism::CallNode) && call.receiver.nil? && call.arguments.nil? && call.block.nil?
      end

      # The factory: option of an association, which replaces the association name as the factory.
      def factory_option(node, args)
        return unless node.name == :association

        pairs = args.select { |arg| hash_node?(arg) }.flat_map(&:elements).grep(Prism::AssocNode)
        value = pairs.find { |pair| symbol_value(pair.key) == :factory }&.value
        value.is_a?(Prism::ArrayNode) ? value.elements.first : value
      end

      def hash_node?(node)
        node.is_a?(Prism::HashNode) || node.is_a?(Prism::KeywordHashNode)
      end

      def symbol_value(node)
        node.is_a?(Prism::SymbolNode) ? node.unescaped.to_sym : nil
      end
    end
  end
end
