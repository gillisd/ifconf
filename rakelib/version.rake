VERSION_FILE_PATH = File.expand_path("../lib/ifconf/version.rb", __dir__).freeze
VERSION_PATTERN = /VERSION\s*=\s*"(\d+\.\d+\.\d+)"/

def read_version_string(source)
  match = source.match(VERSION_PATTERN)
  abort "Could not find VERSION in #{VERSION_FILE_PATH}" unless match
  match[1]
end

def next_patch_version(version_string)
  parts = version_string.split(".").map(&:to_i)
  parts[-1] += 1
  parts.join(".")
end

def bump_version_in_file
  File.open(VERSION_FILE_PATH, File::RDWR, 0o644) do |f|
    f.flock(File::LOCK_EX)
    source = f.read
    old_version = read_version_string(source)
    new_version = next_patch_version(old_version)
    f.rewind
    f.write(source.sub(VERSION_PATTERN, "VERSION = \"#{new_version}\""))
    f.truncate(f.pos)
    puts "Version bumped from #{old_version} to #{new_version}"
  end
end

def show_current_version
  require_relative "../lib/ifconf/version"
  puts "Current version: #{Ifconf::VERSION}"
end

def commit_version_change
  require_relative "../lib/ifconf/version"
  sh "git add #{VERSION_FILE_PATH}"
  sh "git commit -m 'Bump version to #{Ifconf::VERSION}'"
end

def revert_version_bump
  last_message = `git log -1 --pretty=%B`.strip
  abort "Last commit does not appear to be a version bump." unless last_message.start_with?("Bump version to ")

  sh "git revert HEAD --no-edit"
  puts "Version bump reverted."
end

namespace :version do
  desc "Display the current version"
  task(:current) { show_current_version }

  desc "Bump the patch version"
  task(:bump) { bump_version_in_file }

  desc "Commit the version change"
  task(:commit) { commit_version_change }

  desc "Revert the last version bump commit"
  task(:revert) { revert_version_bump }
end

namespace :release do
  desc "Bump version, commit, and release"
  task full: ["version:bump", "version:commit", :release]
end
