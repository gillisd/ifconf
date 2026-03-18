# Mixin for commands that render ERB templates to files or stdout.
module Templateable
  include CommandKit::FileUtils

  # Raised when a template file cannot be found.
  class TemplateNotFoundError < StandardError
  end

  DIR_PATH = Pathname(__dir__).freeze
  TEMPLATES_DIR = DIR_PATH.join("templates").freeze

  def self.add_dry_run_option(base)
    base.option :dry_run, long: "--dry-run", short: "-n",
                          desc: "Show the output of the file, and don't touch the file system"
  end

  def self.included(base)
    add_dry_run_option(base)
  end

  def template_path(fragment = "")
    TEMPLATES_DIR.glob(fragment).first&.expand_path
  end

  def template(template_name, file)
    case [options, resolve_template(template_name)]
    in { dry_run: true }, Pathname => path then do_dry_run(path)
    in Hash, Pathname => path then apply_template(path, file)
    end
  end

  private

  def apply_template(path, file)
    erb path.to_s, file
  end

  def do_dry_run(path)
    result = erb path.to_s
    stderr.puts colors.bold(colors.cyan("WOULD HAVE WRITTEN:"))
    stderr.puts colors.bold(colors.white("-------------------"))
    stdout.puts result
  end

  def resolve_template(template_name)
    ext_name = Pathname(template_name.to_s).extname.to_s
    template_name = template_name
                    .to_s
                    .gsub(Regexp.new("#{ext_name}$"), "")
                    .then { Pathname(it) }

    path = ["#{template_name}.erb", "#{template_name}.*.erb"]
           .filter_map { template_path it }
           .find(&:exist?)

    return path if path

    raise TemplateNotFoundError, "The template #{template_name.inspect} was not found in #{template_path}"
  end
end
