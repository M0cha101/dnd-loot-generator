class GenerateController < ApplicationController
  # Guests can roll too, so the login page lets visitors try it before signing up. Nothing is
  # saved here, and rack-attack still limits how often one visitor can roll.
  skip_before_action :require_login

  # POST /generate  { mode: "classic" | "ai" }
  # Returns freshly generated (unsaved) items, in the same shape the frontend's item cards use:
  #   { mode: "classic" | "ai", items: [...], notice: "..." or null }
  # `mode` is the mode that actually made the items: AI falls back to Classic if it fails.
  # 503 with a friendly { error: "..." } when there's nothing to roll yet (no effects in db/seeds/themes/)
  def create
    render json: LootGenerator.new.call(mode: params[:mode])
  rescue ClassicItemGenerator::NoEffectsError => e
    render json: { error: e.message }, status: :service_unavailable
  end
end
