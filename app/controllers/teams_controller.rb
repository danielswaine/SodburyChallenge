class TeamsController < ApplicationController
  before_action :user_logged_in?
  before_action :find_team, only: [:edit, :log, :update_times, :update,
                                   :score, :update_score, :destroy]
  before_action :team_times_saved?, only: [:score, :update_score]

  # GET /teams
  def index
    @challenges = Challenge.all
    respond_to do |format|
      format.html # index.html.erb
      format.pdf do # index.pdf.prawn
        redirect_with_no_teams_flash unless teams_on_date?
      end
    end
  end

  def public_times
    @challenges = Challenge.all
    respond_to do |format|
      format.pdf do # public_times.pdf.prawn
        redirect_with_no_teams_flash unless teams_on_date?
      end
    end
  end

  # GET /teams/new
  def new
    @team = Team.new
  end

  # GET /teams/:id/edit
  def edit
    respond_to do |format|
      format.html # edit.html.erb
      format.pdf do # edit.pdf.prawn
        if @team.members.empty?
          flash[:danger] = 'No members added.'
          redirect_to edit_team_path(@team)
        end
      end
    end
  end

  # GET /teams/:id/log
  def log; end

  # PATCH /teams/:id/log
  def update_times
    if @team.update(team_params)
      if @team.visited.present? && @team.score.nil?
        flash[:warning] = "#{@team.name} has no score until its start, phone in and finish times are complete."
      else
        flash[:success] = 'Team times saved.'
      end
      redirect_to root_path
    else
      render 'log'
    end
  end

  # GET /teams/:id/score
  def score; end

  # PATCH /teams/:id/score
  def update_score
    if @team.update(team_params)
      if @team.score
        flash[:success] = 'Team score saved.'
      else
        flash[:warning] = "#{@team.name} still needs scoring. Enter its checkpoints, or 0 if it didn't visit any."
      end
      redirect_to teams_path
    else
      render 'score'
    end
  end

  # POST /teams
  def create
    @team = Team.new(team_params)
    if @team.save
      flash[:success] = 'Team created successfully.'
      redirect_to teams_path
    else
      render 'new'
    end
  end

  # PATCH|PUT /teams/:id
  def update
    if @team.update(team_params)
      flash[:success] = 'Team updated successfully.'
      redirect_to teams_path
    else
      render 'edit'
    end
  end

  # DELETE /teams/:id
  def destroy
    @team.destroy
    flash[:success] = 'Team deleted successfully.'
    redirect_to teams_path
  end

  private

  def find_team
    @team = Team.find(params[:id])
  end

  def teams_on_date?
    Team.on_date(params[:date]).exists?
  end

  def redirect_with_no_teams_flash
    flash[:danger] = 'No teams added.'
    redirect_to teams_path
  end

  def team_params
    params.require(:team).permit(
      :challenge_id, :group, :name, :planned_start_time, :actual_start_time,
      :phone_in_time, :finish_time, :visited, :score, :manually_disqualified,
      :dropped_out, :forgot_to_phone_in
    )
  end

  def user_logged_in?
    unless logged_in?
      store_location
      flash[:danger] = 'Please log in to manage teams.'
      redirect_to login_url
    end
  end

  def team_times_saved?
    if @team.actual_start_time.to_s.empty?
      flash[:danger] = 'Please submit team start time before scoring.'
      redirect_to log_team_path(@team)
    elsif @team.phone_in_time.to_s.empty? && !@team.forgot_to_phone_in?
      flash[:danger] = 'Please submit phone in time (or mark as forgotten) before scoring.'
      redirect_to log_team_path(@team)
    elsif @team.finish_time.to_s.empty? && !@team.dropped_out?
      flash[:danger] = 'Please submit finish time (or mark as dropped out) before scoring.'
      redirect_to log_team_path(@team)
    end
  end
end
