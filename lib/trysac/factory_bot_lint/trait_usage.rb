# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Trait definitions and uses found by scanning the configured paths with Prism.
    class TraitUsage
      # @return [Array<TraitScanner::Definition>] every trait defined in a factory
      attr_reader :definitions
      # @return [Set<Array(String, String)>] used traits as factory and trait name; the factory may be nil
      attr_reader :uses
      # @return [Set<String, Symbol>] factories with a dynamic trait use (+:all+ for any factory)
      attr_reader :dynamic

      # @param definitions [Array] trait definitions
      # @param uses [Set<Array(String, String)>] used traits as factory and trait name
      # @param dynamic [Set] factories used with a non-literal trait
      def initialize(definitions, uses, dynamic)
        @definitions = definitions
        @uses = uses
        @dynamic = dynamic
      end

      # @param name [String, Symbol] a trait name
      # @param factories [Array<String>, nil] the factories whose uses count, or nil for any factory
      # @return [Boolean] whether some file uses the trait with one of those factories
      def used?(name, factories = nil)
        uses.any? do |factory, trait|
          trait == name.to_s && (factory.nil? || factories.nil? || factories.include?(factory))
        end
      end

      # @param factory [String, Symbol] a factory name
      # @return [Boolean] whether a dynamic trait use may refer to the factory
      def dynamic?(factory)
        dynamic.include?(:all) || dynamic.include?(factory.to_s)
      end

      # Scans every Ruby file under the configured spec paths.
      #
      # @param config [Config] the run settings, including the file limits
      # @return [TraitUsage]
      # @raise [LimitError] when there are too many files or a file is too large
      def self.scan(config)
        scanners = files(config).map { |path| scan_file(path, config) }
        new(scanners.flat_map(&:definitions), scanners.flat_map { |s| s.uses.to_a }.to_set,
            scanners.flat_map { |s| s.dynamic.to_a }.to_set)
      end

      def self.scan_file(path, config)
        scanner = TraitScanner.new(path.delete_prefix("#{config.root}/"))
        Prism.parse(read(path, config)).value.accept(scanner)
        scanner
      end

      def self.files(config)
        list = config.spec_paths.flat_map { |path| expand(File.expand_path(path, config.root)) }.uniq.sort
        raise LimitError, "more than #{config.max_files} files to scan" if list.size > config.max_files

        list
      end

      def self.expand(path)
        return [path] if File.file?(path)
        return [] unless File.directory?(path)

        Dir.glob("**/*.rb", base: path).map { |file| File.join(path, file) }
      end

      def self.read(path, config)
        raise LimitError, "file larger than #{config.max_file_bytes} bytes" if File.size(path) > config.max_file_bytes

        File.read(path)
      end

      private_class_method :scan_file, :files, :expand, :read
    end
  end
end
