# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Helpers of {Runner}: rollback, error capture and the second-create probe.
    module RunnerSupport
      private

      def taken_attributes(factory)
        rolled_back do
          FactoryBot.create(factory.name)
          taken_on_second(factory)
        end
      rescue StandardError
        []
      end

      def taken_on_second(factory)
        FactoryBot.create(factory.name)
        []
      rescue ::ActiveRecord::RecordInvalid => e
        return [] unless e.record.is_a?(factory.build_class)

        taken = e.record.errors.details.select { |_, details| details.any? { |detail| detail[:error] == :taken } }
        taken.keys.map(&:to_s).sort
      end

      def timed_create(name)
        started = @config.clock.call
        error = create_capturing(name)
        [error, ((@config.clock.call - started) * 1000).round]
      end

      def create_capturing(name, *traits)
        FactoryBot.create(name, *traits)
        nil
      rescue StandardError => e
        e
      end

      def describe(error)
        if error.is_a?(::ActiveRecord::RecordInvalid)
          clip(error.record.errors.full_messages.join(", "))
        else
          clip("#{error.class}: #{error.message}")
        end
      end

      def related_factories(name)
        parents = FactoryBot.factories.to_h { |f| [f.name.to_s, parent_name(f)] }
        related = [name]
        parents.each_key { |child| related << child if ancestry(child, parents).include?(name) }
        related.concat(ancestry(name, parents)).uniq.flat_map { |factory| names_of(factory) }
      end

      # A factory name and its aliases.
      def names_of(name)
        factory = FactoryBot.factories.to_a.find { |candidate| candidate.name.to_s == name }
        factory ? factory.names.map(&:to_s) : [name]
      end

      def ancestry(name, parents)
        chain = []
        current = parents[name]
        while current && !chain.include?(current)
          chain << current
          current = parents[current]
        end
        chain
      end

      def parent_name(factory)
        parent = factory.send(:parent)
        parent.respond_to?(:name) ? parent.name.to_s : nil
      rescue StandardError
        nil
      end

      def clip(text)
        text.to_s[0, 200]
      end

      def rolled_back
        result = nil
        ::ActiveRecord::Base.transaction(requires_new: true) do
          result = yield
          raise ::ActiveRecord::Rollback
        end
        result
      end
    end
  end
end
