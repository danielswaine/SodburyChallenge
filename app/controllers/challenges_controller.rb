class ChallengesController < ApplicationController
  before_action :user_logged_in?
  before_action :find_challenge, only: %i[
    show results update publish
    destroy statistics clipper
    map_update map
  ]
  before_action :all_teams_scored?, only: [:publish]

  def index
    @challenges = Challenge.all.order(date: :desc).order(:time_allowed)
  end

  def show
    @goals ||= @challenge.goals
    respond_to do |format|
      format.html # show.html.erb
      format.pdf do # show.pdf.prawn
        if @goals.empty?
          flash[:danger] = 'No checkpoints added.'
          redirect_to challenge_path(@challenge)
        end
      end
    end
  end

  def clipper
    respond_to do |format|
      format.pdf do # clipper.pdf.prawn
        unless @challenge.goals.where(start_point: false).exists?
          flash[:danger] = 'No checkpoints added.'
          redirect_to challenge_path(@challenge)
        end
      end
    end
  end

  def master_list
    @goals = Challenge.where(date: params[:date])
                      .map(&:goals)
                      .flatten
                      .group_by(&:checkpoint_id)
                      .sort
    respond_to do |format|
      format.pdf do # master_list.pdf.prawn
        if @goals.empty?
          flash[:danger] = 'No checkpoints added.'
          redirect_to challenge_path(params[:id])
        end
      end
    end
  end

  def team_certificates
    @challenges = Challenge.where(date: params[:date])
    respond_to do |format|
      format.pdf do # team_certificates.pdf.prawn
        unless Team.on_date(params[:date]).exists?
          flash[:danger] = 'No teams added.'
          redirect_to challenge_path(params[:id])
        end
      end
    end
  end

  def new
    @challenge = Challenge.new
  end

  def create
    @challenge = Challenge.new(challenge_params)
    if @challenge.save
      flash[:success] = 'Challenge created successfully.'
      redirect_to challenges_path
    else
      render 'new'
    end
  end

  def destroy
    @challenge.destroy
    flash[:success] = 'Challenge deleted.'
    redirect_to challenges_path
  end

  def update
    if @challenge.update(challenge_params)
      flash[:success] = 'Challenge updated.'
      redirect_to challenges_path
    else
      @goals = @challenge.goals
      flash[:danger] = 'Bonus is incorrectly formatted.'
      render 'show'
    end
  end

  def publish
    if @challenge.update({ id: params[:id], published: true })
      flash[:success] = 'Results published successfully.'
      redirect_to results_path
    else
      flash[:danger] = 'Results could not be published.'
      redirect_to challenges_path
    end
  end

  # GET /challenges/:id/statistics
  def statistics; end

  def map_update
    goals = Challenge.find_goals_from_same_challenge_date(@challenge.date)
    messages = Message.find_messages_from_challenge_date(@challenge.date)

    render json: {
      goals: goals,
      locations: messages
    }
  end

  def map; end

  private

  def find_challenge
    @challenge = Challenge.find(params[:id])
  end

  def challenge_params
    params.require(:challenge).permit(
      :date, :time_allowed, :bonus_one, :bonus_two,
      :bonus_three, :bonus_four, :bonus_five
    )
  end

  def user_logged_in?
    return if logged_in?

    # Background requests (the map's refresh) get a 401 rather than the login
    # page, which they can't use.
    return head :unauthorized if request.xhr?

    store_location
    flash[:danger] = 'Please log in to manage challenges.'
    redirect_to login_url
  end

  def all_teams_scored?
    ready = @challenge.teams.reduce(true) { |memo, team| memo && !team.score.nil? }
    unless ready
      flash[:danger] = 'Please score all teams in the challenge before publishing results.'
      redirect_to teams_path
    end
  end
end
