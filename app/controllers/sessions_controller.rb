class SessionsController < ApplicationController

  def new
  end

  def create
    details = params[:session].is_a?(Hash) ? params[:session] : {}
    user = User.find_by(email: details[:email].to_s.strip.downcase)
    if user && user.authenticate(details[:password].to_s)
      log_in user
      redirect_back_or root_path
    else
      flash.now[:danger] = 'Incorrect email address or password.'
      render 'new'
    end
  end

  def destroy
    if logged_in?
      log_out
      flash[:success] = "You have been logged out."
    end
    redirect_to root_url
  end
end
