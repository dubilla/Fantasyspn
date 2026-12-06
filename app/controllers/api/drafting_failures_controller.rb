module Api
  class DraftingFailuresController < BaseController
    def create
      message = params.expect(failure: [:message])[:message].to_s.scrub.strip.truncate(2000)
      if message.empty?
        render json: { errors: ["Message can't be blank"] }, status: :unprocessable_content
        return
      end

      emailed = notify_commissioners("Drafting-failure") { |administrator| DraftMailer.with(message: message, administrator: administrator).failed }
      render json: { commissioner_emailed: emailed }, status: :created
    end
  end
end
