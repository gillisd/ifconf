require "bundler/gem_tasks"
require "rbconfig"
require "rspec/core/rake_task"
require "rubocop/rake_task"
require 'gempilot/version_task'

Gempilot::VersionTask.new

RSpec::Core::RakeTask.new(:spec) do |t|
  t.exclude_pattern = case RbConfig::CONFIG["host_os"]
                      when /darwin/i then "spec/**/*_linux_spec.rb"
                      when /linux/i then "spec/**/*_darwin_spec.rb"
                      else "spec/**/*_{linux,darwin}_spec.rb"
                      end
end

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
