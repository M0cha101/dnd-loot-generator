class ItemsController < ApplicationController
before_action :set_item, only: [:update, :destroy]
before_action :set_folder, only: [:index, :create]

  def index
    render json: @folder.items.order(:name)
  end

  def create
    @item = @folder.items.new(item_params)
    unless allowed_sources.include?(@item.source)
      return render json: { source: ["isn't allowed"] }, status: :unprocessable_entity
    end

    if @item.save
      render json: @item, status: :created
    else
      render json: @item.errors, status: :unprocessable_entity
    end
  end

  def update
    if @item.update(edit_params)
      render json: @item
    else
      render json: @item.errors, status: :unprocessable_entity
    end
  end

  def destroy
    @item.destroy
    head :no_content
  end

  private

  def set_item
    # Only items in the user's own folders: anyone else's is "not found"
    @item = Item.joins(:folder).where(folders: { user_id: current_user.id }).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Item not found' }, status: :not_found
  end

  def item_params
    params.require(:item).permit(:name, :description, :item_type, :source) # the folder comes from the URL
  end

  # Where a saved item can say it came from: Browse saves "official", Generate saves "classic",
  # Create saves "custom". "ai" only while AI generation is switched on.
  def allowed_sources
    sources = %w[official classic custom]
    sources << "ai" if Rails.configuration.x.ai_enabled
    sources
  end

  # Editing only changes what the person wrote; where it came from and which folder it's in stay put
  def edit_params
    params.require(:item).permit(:name, :description, :item_type)
  end

  def set_folder
    @folder = current_user.folders.find(params[:folder_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Folder not found' }, status: :not_found
  end
end