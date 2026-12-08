class BaseItemsController < ApplicationController
    def random 
      render json: BaseItem.order("RANDOM()").limit(20)
    end
end
