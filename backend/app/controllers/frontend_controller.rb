class FrontendController < ApplicationController
  skip_before_action :require_login

  def index
    send_file Rails.root.join("public", "index.html"),
              type: "text/html", disposition: "inline"
  end
end