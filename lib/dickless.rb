# frozen_string_literal: true

require_relative "dickless/errors"
require_relative "dickless/types"
require_relative "dickless/client"

module Dickless
  # Returns a new Client instance. Convenience wrapper around Client.new.
  #
  #   client = Dickless.new(api_key: "dk_live_...")
  #
  def self.new(**kwargs)
    Client.new(**kwargs)
  end
end
