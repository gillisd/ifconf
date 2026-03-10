require "zeitwerk"

module Ifconfig
  LOADER = Zeitwerk::Loader.for_gem
  LOADER.setup

  class Error < StandardError; end
end
