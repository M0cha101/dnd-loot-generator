class FoldersController < ApplicationController
  before_action :set_folder, only: [:update, :destroy]

  # GET /folders
  def index
    @folders = current_user.folders.order(:position, :name)
    render json: @folders
  end

  # POST /folders
  def create
    @folder = current_user.folders.new(folder_params)
    if @folder.save
      render json: @folder, status: :created
    else
      render json: @folder.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /folders/:id
  def update
    if @folder.update(folder_params)
      render json: @folder
    else
      render json: @folder.errors, status: :unprocessable_entity
    end
  end

  # DELETE /folders/:id
  def destroy
    @folder.destroy
    head :no_content
  end

  private

  def set_folder
    # Only the user's own folders: anyone else's is "not found"
    @folder = current_user.folders.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Folder not found' }, status: :not_found
  end

  def folder_params
    params.require(:folder).permit(:name, :position)
  end
end