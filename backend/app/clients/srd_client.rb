# Only talks to the 5e API
require 'net/http'
require 'json'

class SrdClient
  BASE_URL = 'https://www.dnd5eapi.co/api/2024'

  def equipment_in(category)
    get("/equipment-categories/#{category}")['equipment']
  end

  private

  def get(path)
    url = URI(BASE_URL + path)
    response = Net::HTTP.get(url)
    JSON.parse(response)
  end
end