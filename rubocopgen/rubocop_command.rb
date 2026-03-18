# Generates a .rubocop.yml configuration file from a template.
class Rubocop < CommandKit::Command
  include CommandKit::Colors
  include Templateable

  argument :file, required: false, desc: "Destination file (default: .rubocop.yml)"
  option :document, value: { default: true }, desc: "Enable \"Style/Documentation\" cop" do |value|
    options[:document] = case value
                         in "true" then true
                         in "false" then false
                         end
  end

  def run(file = ".rubocop.yml")
    @document = options[:document]
    template :rubocop, file
  end
end
