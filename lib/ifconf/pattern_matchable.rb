module Ifconf
  # Adds deconstruct_keys (for Ruby pattern matching) to any value object that
  # defines #to_h. Requesting a subset of keys returns a hash narrowed to just
  # the keys that are present.
  module PatternMatchable
    def deconstruct_keys(keys)
      hash = to_h
      keys ? hash.slice(*keys) : hash
    end
  end
end
