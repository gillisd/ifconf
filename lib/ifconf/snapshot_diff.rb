module Ifconf
  # Result of comparing two Snapshots: which interfaces appeared, disappeared,
  # and which common-name interfaces changed state between them.
  class SnapshotDiff
    attr_reader :added, :removed, :changed

    def initialize(added:, removed:, changed:)
      @added = added.freeze
      @removed = removed.freeze
      @changed = changed.freeze
      freeze
    end

    def empty?
      @added.empty? && @removed.empty? && @changed.empty?
    end
  end
end
