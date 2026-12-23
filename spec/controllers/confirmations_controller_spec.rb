require 'spec_helper'

describe ConfirmationsController, type: :controller do
  before do
    request.env["devise.mapping"] = Devise.mappings[:user]
  end

  describe "GET show for a user without a password" do
    let(:user) { FactoryBot.create(:user, confirmed_at: nil, password: nil, password_confirmation: nil, name: nil, location: nil) }
    let(:form) { Nokogiri::HTML(response.body).at_css("form#edit_user") }

    before do
      get :show, params: { confirmation_token: user.confirmation_token }
    end

    it "submits a PATCH to the confirmation update path" do
      expect(form["action"]).to eq(update_user_confirmation_path)
      expect(form.at_css("input[name='_method']")["value"]).to eq("patch")
    end

    it "renders the account fields in order" do
      fields = form.css("input:not([type='hidden']):not([type='submit'])").map { |input| [input["name"], input["type"]] }
      expect(fields).to eq([
                             ["user[name]", "text"],
                             ["user[location]", "text"],
                             ["user[password]", "password"],
                             ["user[password_confirmation]", "password"]
                           ])
    end

    it "labels each field" do
      expect(form.css("label").map { |label| [label["for"], label.text] }).to eq([
                                                                                   ["user_name", "Name*"],
                                                                                   ["user_location", "Location (ie. City, Region, Country)"],
                                                                                   ["user_password", "Password"],
                                                                                   ["user_password_confirmation", "Password confirmation"]
                                                                                 ])
    end

    it "requires and focuses the name field" do
      expect(form.at_css("li#user_name_input")["class"].split).to include("required")
      expect(form.at_css("#user_name")["autofocus"]).to eq("autofocus")
    end

    it "limits the password to the Devise maximum length" do
      expect(form.at_css("#user_password")["maxlength"]).to eq(Devise.password_length.max.to_s)
    end

    it "carries the confirmation token and has a submit button" do
      expect(form.at_css("input[name='confirmation_token']")["value"]).to eq(user.confirmation_token)
      expect(form.at_css("input[type='submit']")["value"]).to eq("Confirm Account")
    end
  end
end
