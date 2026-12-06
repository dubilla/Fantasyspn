module Api
  class LeaguesController < BaseController
    def show
      render json: league_json
    end

    def update
      guide = params.expect(league: [:wrapup_guide])[:wrapup_guide].to_s.delete("\u0000")
      League.current.update!(wrapup_guide: guide)
      render json: league_json
    end

    private

    def league_json
      league = League.current
      { name: league.name, wrapup_guide: league.wrapup_guide.to_s }
    end
  end
end
