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
    column :title do |post|
      safe_join([link_to(post.title, trestle.posts_admin_path(post)), (status_tag("Agent draft", :secondary) if post.drafted_by_agent?)].compact, " ")
    end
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
      if post.drafted_by_agent?
        form_group :drafted_by_agent, label: false do
          status_tag("Agent draft", :secondary)
        end
      end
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
          check_box(:email_owners, label: "Email to owners when published") unless post.past_send_window?
          if post.persisted? && Post.sendable.exists?(post.id)
            concat content_tag(:p, class: "mt-2 mb-0") {
              safe_join([
                "Not emailed yet. ",
                link_to("Email owners now", trestle.email_posts_admin_path(post), class: "btn btn-outline-primary btn-sm",
                  data: { turbo_method: :post, turbo_frame: "_top", turbo_confirm: "Email the saved version of this post to every owner now? Unsaved changes won't be included." })
              ])
            }
          end
        end
      end
      if post.persisted?
        form_group :check, label: "Check the email" do
          safe_join([
            link_to("Preview email", trestle.preview_posts_admin_path(post), target: "_blank", rel: "noopener", class: "btn btn-outline-secondary btn-sm me-2"),
            link_to("Send test to me", trestle.test_email_posts_admin_path(post), class: "btn btn-outline-secondary btn-sm",
              data: { turbo_method: :post, turbo_frame: "_top", turbo_confirm: "Email the saved version of this post to you? Unsaved changes won't be included, and leaving this page discards them." }),
            content_tag(:small, "Uses the saved version of this post. Save as a draft first to check new edits.", class: "form-text text-muted d-block")
          ])
        end
      end
      if post.facts.present?
        row do
          col(lg: 8) { editor :content }
          col(lg: 4) { render "admin/posts/facts", facts: post.facts }
        end
      else
        editor :content
      end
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
      super { email_owners(from: Post.due) if instance.persisted? }
    end

    def update
      super { email_owners(from: Post.due) if instance.errors.empty? }
    end

    def email
      load_instance
      unless email_owners(from: Post.sendable)
        flash[:error] = flash_message("email.unavailable", title: "Not sent", message: "This post has already been emailed or isn't published yet.")
      end
      redirect_to admin.instance_path(instance)
    end

    def preview
      load_instance
      @email = PostMailer.with(post: instance, owner: Owner.new(email: Owner.order(:id).pick(:email) || "owner@example.com")).new.message
      Premailer::Rails::Hook.perform(@email)
      render "preview"
    end

    def test_email
      load_instance
      email = PostMailer.with(post: instance, administrator: current_user).test_copy
      begin
        email.deliver_now
        flash[:message] = flash_message("email.test", title: "Test sent", message: "Sent a test to #{current_user.email}.")
      rescue StandardError => e
        Rails.logger.error("Test email for post #{instance.id} failed: #{e.class}: #{e.message}")
        flash[:error] = flash_message("email.test_failure", title: "Test not sent", message: "Couldn't reach the email service. Try again in a few minutes.")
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
        no_owners = Owner.exists? ? "Every owner has unsubscribed." : "There are no owners to email yet. Add them under Owners."
        flash[:error] = flash_message("email.no_owners", title: "Not sent", message: no_owners)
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
    get :preview, on: :member
    post :test_email, on: :member
  end
end
