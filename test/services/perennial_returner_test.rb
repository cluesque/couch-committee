require "test_helper"

class PerennialReturnerTest < ActiveSupport::TestCase
  setup do
    @list = create(:list, name: "Christmas")
    @elf = create(:movie, name: "Elf")
  end

  test "a watched perennial comes back ten months after it was watched" do
    entry = watched_perennial(@elf, on: Date.new(2026, 12, 20))

    assert_empty PerennialReturner.call(@list, today: Date.new(2027, 10, 19))

    returned = PerennialReturner.call(@list, today: Date.new(2027, 10, 20))

    assert_equal 1, returned.size
    back = returned.first
    assert_equal @elf, back.title
    assert back.not_started?
    assert back.perennial?
    assert entry.reload.watched?, "the earlier watch-through stays as it was"
    assert_equal [ back ], @list.list_entries.active.to_a
  end

  test "it comes back once, keeping its recommendation and tags, at the end of the list" do
    kids = create(:tag, list: @list, name: "Kids")
    entry = watched_perennial(@elf, on: Date.new(2026, 12, 20))
    entry.update!(recommendation: "Every year!", tags: [ kids ])
    other = @list.add(create(:movie))

    back = PerennialReturner.call(@list, today: Date.new(2027, 11, 1)).first
    assert_empty PerennialReturner.call(@list, today: Date.new(2027, 11, 2))

    assert_equal "Every year!", back.recommendation
    assert_equal [ kids ], back.tags
    assert_operator back.sequence, :>, other.sequence
  end

  test "an entry that isn't perennial, or isn't watched, stays put" do
    watch @list.add(@elf), on: Date.new(2026, 12, 20)
    unwatched = @list.add(create(:movie))
    unwatched.update!(perennial: true)

    assert_empty PerennialReturner.call(@list, today: Date.new(2028, 1, 1))
  end

  test "a perennial removed from the list, or added again since, doesn't come back on its own" do
    entry = watched_perennial(@elf, on: Date.new(2026, 12, 20))
    @list.add(@elf).cancel(note: "Enough Elf.")

    assert_empty PerennialReturner.call(@list, today: Date.new(2028, 1, 1))
    assert entry.reload.watched?
  end

  test "only this list's perennials come back" do
    watched_perennial(@elf, on: Date.new(2026, 12, 20))
    other = create(:list)

    assert_empty PerennialReturner.call(other, today: Date.new(2028, 1, 1))
  end

  private
    def watched_perennial(title, on:)
      @list.add(title).tap do |entry|
        entry.update!(perennial: true)
        watch entry, on: on
      end
    end

    def watch(entry, on:)
      WatchRecorder.call(entry, episode: entry.title.episodes.first, date: on)
    end
end
