class BaseItemsController < ApplicationController
    # GET /base_items
    def index
      render json: BaseItem.order(:name)
    end
end
