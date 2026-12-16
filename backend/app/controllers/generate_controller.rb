class GenerateController < ApplicationController
  # POST /generate
  # Returns freshly generated (unsaved) items, in the same shape the frontend's item cards use.
  def create
    render json: { items: ClassicItemGenerator.new.call }
  end
end
