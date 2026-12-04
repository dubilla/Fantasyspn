Trestle.resource(:posts) do
  menu do
    item :posts, icon: "fa fa-file-text-o", priority: 1
  end

  collection do |params|
    posts = Post.includes(:season).order(published_at: :desc)
    params[:season_id].present? ? posts.where(season_id: params[:season_id]) : posts
  end

  build_instance do |attrs|
    Post.new({ season: Season.current }.merge(attrs))
  end

  table do
    column :title, link: true
    column :season do |post|
      link_to post.season.name, trestle.posts_admin_index_path(season_id: post.season_id)
    end
    column :updated_at, header: "Last Updated", align: :center
    column :published_at
    column :email, header: "Email", align: :center do |post|
      case post.email_status
      when :sent then status_tag("Sent #{post.sent_at.to_fs(:email_sent)}", :success)
      when :site_only then status_tag("Site only", :secondary)
      when :on_publish then status_tag("On publish", :info)
      when :sending_soon then status_tag("Sending soon", :info)
      else status_tag("Not sent", :warning)
      end
    end
    actions
  end

  form do |post|
    tab :post do
      text_field :title
      collection_select :season_id, Season.newest_first, :id, :name
      datetime_field :published_at, help: "Times are in #{Time.zone.tzinfo.name.tr('_', ' ')} (#{Time.zone.now.strftime('%Z')})"
      concat hidden_field_tag(:time_zone, Time.zone.tzinfo.name)
      if post.sent_at
        form_group :email, label: "Email" do
          "Emailed to owners #{post.sent_at.to_fs(:email_sent)}"
        end
      else
        sends_on_save = !post.past_send_window? && post.published_at && !post.published_at.future?
        form_group :email, label: "Email", help: ("When checked, saving emails owners now." if sends_on_save) do
          concat check_box(:email_owners, label: "Email to owners when published") unless post.past_send_window?
          if post.persisted? && Post.sendable.exists?(post.id)
            concat content_tag(:p, class: "mt-2 mb-0") {
              safe_join([
                "Not emailed yet. ",
                link_to("Email owners now", trestle.email_posts_admin_path(post), method: :post, class: "btn btn-outline-primary btn-sm",
                  data: { confirm: "Email the saved version of this post to every owner now? Unsaved changes won't be included." })
              ])
            }
          end
        end
      end
      editor :content
      form_group :image do
        concat image_tag(Rails.application.routes.url_helpers.rails_blob_path(instance.header_image, only_path: true)) if instance.header_image.attached?
        raw_file_field :header_image
      end
    end
  end

  params do |params|
    params.require(:post).permit(:title, :season_id, :published_at, :email_owners, :content, :header_image)
  end

  controller do
    def create
      super
      email_owners(from: Post.due) if instance.persisted?
    end

    def update
      super
      email_owners(from: Post.due) if instance.errors.empty?
    end

    def email
      load_instance
      unless email_owners(from: Post.sendable)
        flash[:error] = flash_message("email.unavailable", title: "Not sent", message: "This post has already been emailed or isn't published yet.")
      end
      redirect_to admin.instance_path(instance)
    end

    private

    def email_owners(from:)
      delivery = PostDelivery.new(instance)
      return false unless delivery.deliver(from: from, fail_fast: true)

      sent = "Sent to #{helpers.pluralize(delivery.delivered, 'owner')}."
      if delivery.failures.empty? && delivery.sent?
        flash[:message] = flash_message("email.success", title: "Emailed!", message: sent)
      elsif delivery.failures.empty?
        flash.delete(:message)
        flash[:error] = flash_message("email.no_owners", title: "Not sent", message: "There are no owners to email yet. Add them under Owners.")
      elsif delivery.sent?
        flash.delete(:message)
        flash[:error] = flash_message("email.partial", title: "Some emails failed", message: "#{sent} Couldn't reach #{delivery.failed_owners.map(&:email).to_sentence}.")
      else
        flash.delete(:message)
        retry_note = Post.due.exists?(instance.id) ? "It'll be retried within the hour." : "Try again in a few minutes."
        flash[:error] = flash_message("email.failure", title: "Not sent", message: "Couldn't reach the email service, so nothing went out. #{retry_note}")
      end
      true
    end
  end

  routes do
    post :email, on: :member
  end
end
