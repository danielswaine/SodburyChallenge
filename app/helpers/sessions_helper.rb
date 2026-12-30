module SessionsHelper

  # Logs in the given user. Starts a new session first, so nothing planted in
  # the old one (such as a known CSRF token) carries over. Only the page to
  # return to is kept.
  def log_in(user)
    forwarding_url = session[:forwarding_url]
    request.reset_session
    session[:forwarding_url] = forwarding_url if forwarding_url
    session[:user_id] = user.id
  end

  # Returns true if the given user is the current user.
  def current_user?(user)
    user == current_user
  end

  # Returns the user corresponding to the session cookie.
  def current_user
    if (user_id = session[:user_id])
      @current_user ||= User.find_by(id: user_id)
    end
  end

  # Returns true if the user is logged in, false otherwise.
  def logged_in?
    !current_user.nil?
  end

  # Logs out the current user.
  def log_out
    request.reset_session
    @current_user = nil
  end

  # Redirects to stored location (or to the default).
  def redirect_back_or(default)
    redirect_to(session[:forwarding_url] || default)
    session.delete(:forwarding_url)
  end

  # Stores the URL trying to be accessed.
  def store_location
    session[:forwarding_url] = request.url if request.get?
  end

end
