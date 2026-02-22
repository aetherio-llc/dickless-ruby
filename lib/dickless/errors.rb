# frozen_string_literal: true

module Dickless
  # Base error class for all Dickless SDK errors.
  class Error < StandardError
    attr_reader :code

    def initialize(message, code: nil)
      @code = code
      super(message)
    end
  end

  # Raised when the dickless.io API returns a non-success response.
  class ApiError < Error; end
end
