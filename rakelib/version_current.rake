namespace :version do
  desc "Display the current version"
  task :current do
    require_relative "../lib/ifconf/version"
    puts "Current version: #{Ifconf::VERSION}"
  end
end
