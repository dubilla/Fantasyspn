class CreateLeagues < ActiveRecord::Migration[8.1]
  class League < ActiveRecord::Base; end

  def up
    create_table :leagues do |t|
      t.string :name, null: false
      t.text :wrapup_guide
      t.timestamps
    end

    League.reset_column_information
    League.create!(name: Rails.configuration.x.league_name)
  end

  def down
    drop_table :leagues
  end
end
