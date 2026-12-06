module Api
  class LeaguesController < BaseController
    def show
      league = League.current
      render json: { name: league.name, wrapup_guide: league.wrapup_guide.to_s }
    end
  end
end
