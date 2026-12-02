class ConstrainPostsSeasonId < ActiveRecord::Migration[6.0]
  def change
    change_column_null :posts, :season_id, false
    add_index :posts, :season_id
    add_foreign_key :posts, :seasons
  end
end
