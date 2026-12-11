# Perennial entries come back to their list about a year after they're watched (Christmas movies,
# say). The flag rides along on each watch-through, so a returned entry is perennial too.
class AddPerennialToListEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :list_entries, :perennial, :boolean, null: false, default: false
  end
end
