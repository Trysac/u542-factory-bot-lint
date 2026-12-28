# frozen_string_literal: true

require_relative "factory_bot_lint/version"
require_relative "factory_bot_lint/blank_input_error"
require_relative "factory_bot_lint/text"

# The namespace of the Trysac factory's Ruby libraries.
module Trysac
  # Checks FactoryBot factories: invalid ones, unneeded database writes, slow factories, unused traits and cascades of associations
  module FactoryBotLint
  end
end
