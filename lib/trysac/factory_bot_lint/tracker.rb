# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Subscriber of FactoryBot's run_factory notifications; builds the tree of records one create makes.
    class Tracker
      # A factory run and the runs it caused.
      Node = Struct.new(:name, :children)
      # Strategies that do not write records.
      NON_PERSISTING = %i[build build_stubbed attributes_for null].freeze

      def initialize
        @roots = []
        @stack = []
      end

      # Notification hook: a factory run starts.
      def start(_name, _id, payload)
        node = Node.new(payload[:name].to_s, [])
        parent = @stack.last
        (parent ? parent.children : @roots) << node unless NON_PERSISTING.include?(payload[:strategy])
        @stack.push(node)
      end

      # Notification hook: a factory run ends.
      def finish(_name, _id, _payload)
        @stack.pop
      end

      # @return [Integer] number of records created
      def count
        @roots.sum { |node| size(node) }
      end

      # @return [String] the tree of factory names, such as +comment(post, user)+
      def tree
        @roots.map { |node| render(node) }.join(" ")
      end

      private

      def size(node)
        1 + node.children.sum { |child| size(child) }
      end

      def render(node)
        return node.name if node.children.empty?

        "#{node.name}(#{node.children.map { |child| render(child) }.join(", ")})"
      end
    end
  end
end
