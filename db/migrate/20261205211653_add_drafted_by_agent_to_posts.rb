class AddDraftedByAgentToPosts < ActiveRecord::Migration[8.1]
  def change
    add_column :posts, :drafted_by_agent, :boolean, default: false, null: false
  end
end
