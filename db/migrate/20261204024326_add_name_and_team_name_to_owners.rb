class AddNameAndTeamNameToOwners < ActiveRecord::Migration[7.0]
  def up
    add_column :owners, :name, :string
    add_column :owners, :team_name, :string

    execute "UPDATE owners SET email = lower(regexp_replace(email, '^\\s+|\\s+$', '', 'g'))"
    blank = exec_delete("DELETE FROM owners WHERE email IS NULL OR email = ''")
    duplicates = exec_delete(<<~SQL)
      DELETE FROM owners
      WHERE id NOT IN (SELECT min(id) FROM owners GROUP BY email)
    SQL
    say "Removed #{blank} owners with no email and #{duplicates} duplicate owners"

    change_column_null :owners, :email, false
    add_index :owners, :email, unique: true
  end

  def down
    remove_index :owners, :email
    change_column_null :owners, :email, true
    remove_column :owners, :team_name
    remove_column :owners, :name
  end
end
