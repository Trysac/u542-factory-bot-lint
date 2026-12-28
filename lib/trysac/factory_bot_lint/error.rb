# frozen_string_literal: true

module Trysac
  module FactoryBotLint
    # Base class of every error raised by this library; +code+ is stable and machine-readable.
    class Error < StandardError
      # @return [String] stable machine-readable error code
      attr_reader :code

      # @param message [String] human message, cut to 200 characters
      # @param code [String] stable error code
      def initialize(message = "factory_bot_lint error", code: "error")
        super(message.to_s[0, 200])
        @code = code
      end
    end

    # Raised when an option given to {Config} is invalid.
    class ConfigError < Error
      # @param message [String] what is wrong
      def initialize(message = "invalid configuration")
        super(message, code: "invalid_config")
      end
    end

    # Raised when a limit on the scanned files is exceeded.
    class LimitError < Error
      # @param message [String] which limit was exceeded
      def initialize(message = "limit exceeded")
        super(message, code: "limit_exceeded")
      end
    end

    # Raised when Active Record is not available to create records.
    class EnvironmentError < Error
      # @param message [String] what is missing
      def initialize(message = "environment is not ready")
        super(message, code: "environment_missing")
      end
    end
  end
end
