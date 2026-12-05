class AddDraftedByClaudeToPosts < ActiveRecord::Migration[8.1]
  def change
    add_column :posts, :drafted_by_claude, :boolean, default: false, null: false
  end
end
