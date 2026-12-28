# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Walks the syntax tree of one Ruby file, collecting trait definitions and trait uses.
    class TraitScanner < Prism::Visitor
      # Methods that build a factory and accept trait names.
      FACTORY_METHODS = %i[
        create build build_stubbed attributes_for create_list build_list build_stubbed_list
        attributes_for_list create_pair build_pair build_stubbed_pair attributes_for_pair
      ].freeze
      # Argument node types that can never be a trait name.
      IGNORED = [Prism::IntegerNode, Prism::HashNode, Prism::KeywordHashNode, Prism::BlockArgumentNode].freeze
      # A trait defined inside a factory.
      Definition = Data.define(:factory, :name, :location)

      # @return [Array<Definition>] traits defined in the file
      attr_reader :definitions
      # @return [Set<Array(String, String)>] used traits as factory and trait name; the factory may be nil
      attr_reader :uses
      # @return [Set<String, Symbol>] factories used with a trait that is not a literal (+:all+ for any)
      attr_reader :dynamic

      # @param path [String] path shown in locations
      def initialize(path)
        super()
        @path = path
        @stack = []
        @definitions = []
        @uses = Set.new
        @dynamic = Set.new
        @direct_blocks = []
      end

      # Visitor hook for every method call.
      def visit_call_node(node)
        args = node.arguments&.arguments || []
        scope = factory_scope(node, args)
        inspect_call(node, args)
        @stack.push(scope) if scope
        @direct_blocks << node.block if body_owner?(node, scope)
        super
      ensure
        @stack.pop if scope
      end

      # Visitor hook: only factory and trait bodies resolve bare calls as traits.
      def visit_block_node(node)
        record_bare_uses(node.body) if @direct_blocks.any? { |block| block.equal?(node) }
        super
      end

      private

      def body_owner?(node, scope)
        node.block && (scope || (node.receiver.nil? && node.name == :trait))
      end

      def bare_call?(call)
        call.is_a?(Prism::CallNode) && call.receiver.nil? && call.arguments.nil? && call.block.nil?
      end

      def factory_scope(node, args)
        return unless node.receiver.nil? && node.name == :factory

        symbol_value(args.first)&.to_s
      end

      def inspect_call(node, args)
        record_options(node, args)
        return record_definition(node, args) if node.receiver.nil? && node.name == :trait

        record_factory_call(node, args) if factory_call?(node)
      end

      def record_bare_uses(body)
        calls = body.is_a?(Prism::StatementsNode) ? body.body.select { |call| bare_call?(call) } : []
        calls.each { |call| @uses << [@stack.last, call.name.to_s] }
      end

      def factory_call?(node)
        return false unless FACTORY_METHODS.include?(node.name)

        receiver = node.receiver
        receiver.nil? || (receiver.is_a?(Prism::ConstantReadNode) && receiver.name == :FactoryBot)
      end

      def record_definition(node, args)
        name = symbol_value(args.first)
        factory = @stack.last
        return unless name && factory

        location = "#{@path}:#{node.location.start_line}"
        @definitions << Definition.new(factory: factory, name: name.to_s, location: location)
      end

      def record_factory_call(node, args)
        first, *rest = args
        return if first.nil? || hash_node?(first)

        factory = symbol_value(first)
        @dynamic << :all if factory.nil?
        rest = rest.drop(1) if node.name.to_s.end_with?("_list")
        rest.each { |arg| record_trait_argument(arg, factory) }
      end

      def record_trait_argument(arg, factory)
        if arg.is_a?(Prism::SymbolNode)
          @uses << [factory&.to_s, arg.unescaped]
        elsif IGNORED.none? { |type| arg.is_a?(type) }
          @dynamic << (factory ? factory.to_s : :all)
        end
      end

      def record_options(_node, args)
        hint = symbol_value(args.first)&.to_s
        args.each do |arg|
          next unless hash_node?(arg)

          arg.elements.each { |element| record_option(element, hint) if element.is_a?(Prism::AssocNode) }
        end
      end

      def record_option(assoc, hint)
        key = symbol_value(assoc.key)
        return unless assoc.value.is_a?(Prism::ArrayNode) && %i[traits factory].include?(key)

        symbols = assoc.value.elements.filter_map { |element| symbol_value(element)&.to_s }
        hint, *symbols = symbols if key == :factory
        symbols.each { |name| @uses << [hint, name] }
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
