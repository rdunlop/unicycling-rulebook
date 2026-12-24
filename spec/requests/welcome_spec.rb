require 'spec_helper'

describe "Welcome", type: :request do
  describe "GET /welcome/index_all" do
    it "lists the rulebooks as HTML" do
      get "/welcome/index_all"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/html")
      expect(response.body).to include(Rulebook.first.rulebook_name)
    end

    it "responds 406 to a request for JSON by extension" do
      get "/welcome/index_all.json"

      expect(response).to have_http_status(:not_acceptable)
    end

    it "responds 406 to a request for JSON by Accept header" do
      get "/welcome/index_all", headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:not_acceptable)
    end
  end
end
