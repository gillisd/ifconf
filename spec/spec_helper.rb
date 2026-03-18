require 'ifconfig'
require_relative 'support/fixtures'

Network = Ifconfig::Network

RSpec.configure do |config|
  config.include Fixtures

  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
end
