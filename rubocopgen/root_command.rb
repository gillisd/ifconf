# Top-level CLI command that dispatches to subcommands.
class Root
  include CommandKit::Commands

  command Generate, aliases: ["g"]
end
