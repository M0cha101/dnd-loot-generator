class BaseItemsController < ApplicationController
    # GET /base_items
    def index
      render json: BaseItem.order(:name)
    end

    def random
      render json: BaseItem.order("RANDOM()").limit(20)
    end
end
