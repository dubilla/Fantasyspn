Trestle.resource(:owners) do
  menu do
    item :owners, icon: "fa fa-address-book", priority: 3
  end

  collection do
    Owner.ordered
  end

  table do
    column :email, link: true
    column :name do |owner|
      owner.name.to_s
    end
    column :team_name, header: "Team" do |owner|
      owner.team_name.to_s
    end
    actions
  end

  form do |owner|
    email_field :email, help: "Posts are emailed here."
    text_field :name
    text_field :team_name, label: "Team"
  end

  params do |params|
    params.require(:owner).permit(:email, :name, :team_name)
  end
end
