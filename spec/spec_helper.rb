require "ifconf"
require_relative "support/fixtures"
require_relative "support/interface_factories"

Network = Ifconf::Network

RSpec.configure do |config|
  config.include Fixtures
  config.include InterfaceFactories

  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
end
