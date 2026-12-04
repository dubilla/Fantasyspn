class AddEmailOwnersToPosts < ActiveRecord::Migration[7.0]
  class Post < ActiveRecord::Base; end

  def up
    add_column :posts, :email_owners, :boolean, default: true, null: false
    Post.reset_column_information
    Post.where(sent_at: nil).where("published_at < ?", 24.hours.ago).update_all(email_owners: false)
  end

  def down
    remove_column :posts, :email_owners
  end
end
