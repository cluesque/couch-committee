# The streaming and rental services each person uses ("My services"), by TMDB provider ID. Lists
# can then show just what someone can actually watch. It's a per-person setting, not per list.
class CreateUserServices < ActiveRecord::Migration[8.1]
  def change
    create_table :user_services do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.integer :provider_id, null: false

      t.timestamps
    end
    add_index :user_services, [ :user_id, :provider_id ], unique: true
  end
end
