require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "rubocop/rake_task"
require 'gempilot/version_task'

Gempilot::VersionTask.new
RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new do |task|
  task.patterns = ["lib/**/*.rb", "spec/**/*.rb", "Gemfile"]
end

namespace :zeitwerk do
  desc "Verify all files follow Zeitwerk naming conventions"
  task :validate do
    ruby "-e", <<~RUBY
      require 'ifconf'
      Ifconf.loader.eager_load(force: true)
      puts 'Zeitwerk: All files loaded successfully.'
    RUBY
  end
end

task default: %i[spec rubocop]
