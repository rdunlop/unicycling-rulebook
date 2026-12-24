require 'spec_helper'

describe BulkUsersController, type: :controller do
  before do
    sign_in FactoryBot.create(:admin_user)
  end

  describe "GET index" do
    it "renders the e-mail list form" do
      get :index

      form = Nokogiri::HTML(response.body).at_css("form[action='#{bulk_users_path}']")
      expect(form.at_css("label[for='new_users_emails']").text).to eq("Comma-delimited emails*")
      expect(form.at_css("textarea")["name"]).to eq("new_users[emails]")
      expect(form.at_css("input[type='submit']")["value"]).to eq("Create Accounts and send e-mails")
    end
  end
end
