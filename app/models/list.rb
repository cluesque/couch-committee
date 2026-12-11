class List < ApplicationRecord
  # The list everyone starts with (see User#create_just_me_list).
  JUST_ME = "Just Me"

  has_many :list_memberships, dependent: :destroy
  has_many :users, through: :list_memberships
  has_many :list_entries
  has_many :tags, -> { order(:name) }, dependent: :destroy
  has_many :viewings, through: :list_entries

  scope :kept, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }

  validates :name, presence: true

  # Hides the list from everyone on it. Its entries, history, and members stay, so it can be
  # restored.
  def soft_delete
    update!(deleted_at: Time.current)
  end

  def restore
    update!(deleted_at: nil)
  end

  # There's no pending-invite state: someone not yet signed up gets a User with just their email,
  # which they claim on first Google sign-in.
  def invite(email)
    transaction do
      list_memberships.create!(user: User.find_or_create_by!(email: email))
    end
  end

  # Returns the new entry, unsaved with errors if the title is already active here. Adding a watched
  # perennial again before it comes back on its own keeps it perennial.
  def add(title, recommendation: nil)
    list_entries.create(title: title, recommendation: recommendation, perennial: perennial_again?(title),
      sequence: list_entries.maximum(:sequence).to_i + 1)
  end

  # Watched perennials waiting to come back, soonest first. Only the latest entry for each title
  # counts: one that's been added again, or removed since, isn't waiting.
  def resting_perennials
    latest_ids = list_entries.group(:title_id).maximum(:id).values
    list_entries.watched.where(perennial: true, id: latest_ids).includes(:title, :tags, :viewings).sort_by(&:returns_on)
  end

  # Every viewing on this list, whether or not its entry is finished, plus each cancelled entry,
  # most recent first. A mix of Viewings and ListEntries.
  def history
    events = viewings.includes(:episode, list_entry: :title) + list_entries.cancelled.includes(:title)

    events.sort_by do |event|
      event.is_a?(Viewing) ? [ event.date, event.created_at ] : [ event.cancelled_at.to_date, event.cancelled_at ]
    end.reverse
  end

  # Puts the given active entries in the given order, among the places they already hold, then
  # numbers the whole active list 1, 2, 3…. With the list filtered to movies, say, the movies are
  # reshuffled among their own places while the series between them stay put. Ids that aren't
  # active entries here are ignored, and an entry the client didn't know about keeps its place.
  def reorder(list_entry_ids)
    active = list_entries.active.order(:sequence, :id).to_a
    by_id = active.index_by(&:id)
    moving = list_entry_ids.map(&:to_i).uniq.filter_map { |id| by_id[id] }
    places = active.each_index.select { |index| active[index].in?(moving) }

    arranged = active.dup
    places.zip(moving).each { |place, entry| arranged[place] = entry }

    transaction do
      arranged.each.with_index(1) { |entry, sequence| entry.update!(sequence: sequence) unless entry.sequence == sequence }
    end
  end

  private
    # Whether the title's latest entry here is a watched perennial, waiting to come back.
    def perennial_again?(title)
      latest = list_entries.where(title: title).order(:id).last
      latest.present? && latest.perennial? && latest.watched?
    end
end
