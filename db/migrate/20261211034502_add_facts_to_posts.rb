class AddFactsToPosts < ActiveRecord::Migration[8.1]
  def change
    add_column :posts, :facts, :jsonb
  end
end
