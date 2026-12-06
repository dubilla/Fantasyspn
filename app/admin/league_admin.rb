Trestle.resource(:league, singular: true) do
  menu do
    item :league, icon: "fa fa-trophy", priority: 3
  end

  remove_action :new, :create, :destroy

  instance { League.current }

  form do
    text_field :name
    text_area :wrapup_guide, rows: 30, help: "The agent follows this when it drafts the weekly wrapup"
  end

  params do |params|
    params.require(:league).permit(:name, :wrapup_guide)
  end
end
