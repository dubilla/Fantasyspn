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
    column :subscription, header: "Emails", align: :center do |owner|
      if owner.subscribed?
        status_tag("Subscribed", :success)
      else
        status_tag("Unsubscribed #{owner.unsubscribed_at.to_date.to_fs(:short_date)}", :secondary)
      end
    end
    actions
  end

  form do |owner|
    email_field :email, help: "Posts are emailed here."
    text_field :name
    text_field :team_name, label: "Team"
    if owner.persisted? && owner.subscribed?
      form_group :subscription, label: "Emails" do
        safe_join([
          content_tag(:p, "Posts are emailed to this owner.", class: "mb-2"),
          link_to("Unsubscribe", trestle.unsubscribe_owners_admin_path(owner), class: "btn btn-outline-danger btn-sm",
            data: { turbo_method: :post, turbo_frame: "_top", turbo_confirm: "Stop emailing posts to #{owner.email}? Only do this if they asked." })
        ])
      end
    elsif owner.persisted?
      form_group :subscription, label: "Emails" do
        safe_join([
          content_tag(:p, "Unsubscribed #{owner.unsubscribed_at.to_fs(:email_sent)}. Posts aren't emailed to this owner.", class: "mb-2"),
          link_to("Resubscribe", trestle.resubscribe_owners_admin_path(owner), class: "btn btn-outline-primary btn-sm",
            data: { turbo_method: :post, turbo_frame: "_top", turbo_confirm: "Start emailing posts to #{owner.email} again? Only do this if they asked." })
        ])
      end
    end
  end

  params do |params|
    params.require(:owner).permit(:email, :name, :team_name)
  end

  controller do
    def unsubscribe
      load_instance
      instance.unsubscribe!
      flash[:message] = flash_message("unsubscribe.success", title: "Unsubscribed", message: "Posts won't be emailed to #{instance.email}.")
      redirect_to admin.instance_path(instance)
    end

    def resubscribe
      load_instance
      instance.resubscribe!
      flash[:message] = flash_message("resubscribe.success", title: "Resubscribed", message: "Posts will be emailed to #{instance.email} again.")
      redirect_to admin.instance_path(instance)
    end
  end

  routes do
    post :unsubscribe, on: :member
    post :resubscribe, on: :member
  end
end
