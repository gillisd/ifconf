# frozen_string_literal: true

require "zeitwerk"

module Ifconfig
  LOADER = Zeitwerk::Loader.for_gem
  LOADER.ignore("#{__dir__}/ifconfig/errors.rb")
  LOADER.setup
end

require_relative "ifconfig/errors"
