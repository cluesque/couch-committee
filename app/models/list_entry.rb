class ListEntry < ApplicationRecord
  ACTIVE_STATES = %w[ not_started in_progress ].freeze
  # How long a watched perennial rests before it's back on the list: "next year", give or take, so
  # a Christmas movie watched in December is back in time for the next season.
  RETURNS_AFTER = 10.months

  belongs_to :list
  belongs_to :title
  has_many :viewings
  has_many :list_entry_tags, dependent: :destroy
  has_many :tags, -> { order(:name) }, through: :list_entry_tags

  enum :state, { not_started: 0, in_progress: 1, watched: 2, cancelled: 3 }, validate: true

  scope :active, -> { where(state: ACTIVE_STATES) }

  # Why it's on the list, in the words of whoever added it. Optional.
  normalizes :recommendation, with: ->(text) { text.squish.presence }

  validates :sequence, numericality: { only_integer: true }
  validates :cancelled_at, presence: true, if: :cancelled?
  validates :recommendation, length: { maximum: 500 }
  validates :title, uniqueness: { scope: :list, conditions: -> { active }, message: "is already on this list" },
    if: :active?

  def active?
    state.in?(ACTIVE_STATES)
  end

  # "We decided not to watch this", as opposed to finishing it. The entry stays, with its note, in
  # the list's history.
  def cancel(note: nil)
    update(state: :cancelled, cancelled_at: Time.current, cancel_note: note.presence)
  end

  # Only this entry's viewings count, so a rewatch starts from the first episode again.
  def remaining_episodes
    title.episodes.reject { |episode| viewed?(episode) }
  end

  def viewed?(episode)
    viewings.any? { |viewing| viewing.episode_id == episode.id }
  end

  # The state this entry's viewings call for. A cancelled entry stays cancelled.
  def state_from_viewings
    if cancelled? then state
    elsif viewings.none? then "not_started"
    elsif remaining_episodes.empty? then "watched"
    else "in_progress"
    end
  end

  # When a watched perennial comes back to its list (see PerennialReturner).
  def returns_on
    last_viewed_on + RETURNS_AFTER if perennial? && watched? && last_viewed_on
  end

  # No later entry for this title on this list, so this is the one that counts for coming back.
  def latest?
    !list.list_entries.where(title_id: title_id).where(id: (id + 1)..).exists?
  end

  def next_episode
    remaining_episodes.first
  end

  def last_viewed_on
    viewings.map(&:date).max
  end

  # Nothing left to watch is out yet. An episode without a date is assumed to be available.
  def upcoming?(today = Date.current)
    remaining = remaining_episodes
    remaining.any? && remaining.all? { |episode| episode.available_on&.after?(today) }
  end
end
