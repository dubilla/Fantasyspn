class AddUnsubscribedAtToOwners < ActiveRecord::Migration[8.1]
  def change
    add_column :owners, :unsubscribed_at, :datetime
  end
end
