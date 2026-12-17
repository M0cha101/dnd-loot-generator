class ItemsController < ApplicationController
before_action :set_item, only: [:update, :destroy]
before_action :set_folder, only: [:index, :create]

  def index
    render json: @folder.items.order(:name)
  end

  def create
    @item = @folder.items.new(item_params)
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
    @item = Item.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Item not found' }, status: :not_found
  end

  def item_params
    params.require(:item).permit(:folder_id, :name, :description, :item_type, :source)
  end

  # Editing only changes what the person wrote; where it came from and which folder it's in stay put
  def edit_params
    params.require(:item).permit(:name, :description, :item_type)
  end

  def set_folder
    @folder = Folder.find(params[:folder_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Folder not found' }, status: :not_found
  end
end