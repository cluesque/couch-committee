# Puts a list's perennials back on it once they're due: each one becomes a fresh, unwatched entry,
# like "Add to list again", keeping its recommendation and tags. There are no background jobs, so
# this runs when the list is looked at.
class PerennialReturner
  def self.call(...)
    new(...).call
  end

  def initialize(list, today: Date.current)
    @list, @today = list, today
  end

  # Returns the new entries.
  def call
    due = @list.resting_perennials.select { |entry| entry.returns_on <= @today }
    sequence = @list.list_entries.maximum(:sequence).to_i

    due.sort_by(&:sequence).filter_map do |entry|
      bring_back(entry, sequence += 1)
    end
  end

  private
    # create! saves the entry and its tags in one transaction. Someone else's page view may have just brought it back. The active-entry index makes sure
    # that happens once, so losing that race just means skipping it.
    def bring_back(entry, sequence)
      @list.list_entries.create!(title: entry.title, perennial: true, recommendation: entry.recommendation,
        tags: entry.tags, sequence: sequence)
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
      nil
    end
end
