require 'spec_helper'

# Text from the rich text editor is shown as sanitized HTML. All other text is shown as text.
# The front page and FAQ are editor fields. The copyright is a plain field.
describe "Displaying user-entered text", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:script) { "<script>unwanted()</script>" }
  let(:escaped_script) { "&lt;script&gt;unwanted()&lt;/script&gt;" }

  # HTML typed into the copyright, which is a plain field.
  let(:copyright) do
    %(<u>copyright</u> <a href="javascript:copyrighted()">link</a><script>copyrighted()</script>)
  end

  let(:escaped_title) { "Title &lt;script&gt;heading()&lt;/script&gt;" }

  def rich_text(name)
    %(<h2>#{name} heading</h2><p onclick="unwanted()"><u>#{name}</u> <a href="javascript:unwanted()">link</a></p>#{script})
  end

  def expect_clean(html, *names)
    names.each do |name|
      expect(html).to include("<h2>#{name} heading</h2>", "<u>#{name}</u>")
    end
    expect(html).not_to include("unwanted")
  end

  let(:rulebook) { Rulebook.current_rulebook }
  let(:admin) { FactoryBot.create(:admin_user) }
  let(:committee) { FactoryBot.create(:committee, preliminary: false) }
  let(:proposal) { FactoryBot.create(:proposal, :review, committee: committee, owner: admin, title: "Title <script>heading()</script>") }
  let(:discussion) do
    FactoryBot.create(:discussion, committee: committee, owner: admin, body: rich_text("opening"))
  end
  let(:comment) { FactoryBot.create(:comment, discussion: discussion, user: admin, comment: rich_text("comment")) }

  def create_revision(prefix)
    fields = %i[background rule_text body references change_description]
    FactoryBot.create(:revision, proposal: proposal, user: admin,
                                 **fields.index_with { |field| rich_text("#{prefix}#{field}") })
  end

  def expect_copyright_as_text(html)
    expect(html).to include(ERB::Util.html_escape(copyright))
    expect(html).not_to include("<u>copyright</u>", "<script>copyrighted", 'href="javascript:copyrighted')
  end

  def mail_part(mail, type)
    mail.public_send(:"#{type}_part").body.decoded
  end

  before do
    rulebook.update!(front_page: rich_text("front"), faq: rich_text("faq"), copyright: copyright)
  end

  describe "pages" do
    it "shows the front page and footer" do
      get root_path
      expect_clean(response.body, "front")
      expect_copyright_as_text(response.body)
    end

    it "shows the help page" do
      get welcome_help_path
      expect_clean(response.body, "faq")
      expect_copyright_as_text(response.body)
    end

    it "shows a rulebook" do
      sign_in admin
      get rulebook_path(rulebook)
      expect_clean(response.body, "front", "faq")
      expect_copyright_as_text(response.body)
    end

    it "shows the configuration" do
      sign_in admin
      get configuration_path(rulebook)
      expect_clean(response.body, "front", "faq")
      expect_copyright_as_text(response.body)
    end

    it "shows a discussion and its comments" do
      comment
      sign_in admin
      get discussion_path(discussion)
      expect_clean(response.body, "opening", "comment")
    end

    it "shows a proposal, its revisions and its title" do
      create_revision("old_")
      create_revision("new_")
      sign_in admin
      get proposal_path(proposal)
      expect(response.body).to include(escaped_title)
      expect_clean(response.body, "new_background", "new_rule_text", "new_body", "new_references",
                   "new_change_description", "old_change_description")
    end

    it "shows sign-up comments to an admin as text, keeping line breaks" do
      user = FactoryBot.create(:user, comments: "#{script}\r\nsecond line")
      sign_in admin
      get edit_admin_user_path(user)
      expect(response.body).to include("#{escaped_script}<br>second line")
      expect(response.body).not_to include(script)
    end

    it "shows a vote comment as text, keeping line breaks" do
      create_revision("")
      FactoryBot.create(:vote, proposal: proposal, user: admin, comment: "#{script}\nsecond line")
      sign_in admin
      get proposal_path(proposal)
      expect(response.body).to include("#{escaped_script}<br>second line")
    end
  end

  describe "mail" do
    before { create_revision("") }

    it "sanitizes a new comment" do
      mail = UserMailer.discussion_comment_added(comment, [admin.email])
      expect_clean(mail_part(mail, :html), "comment")
      expect_copyright_as_text(mail_part(mail, :html))
      body, footer = mail_part(mail, :text).split("\n--------\n")
      expect(body).not_to include("unwanted", "<u>", "<h2>")
      expect(footer).to include("copyright #{copyright}")
    end

    it "sanitizes a new discussion" do
      mail = UserMailer.discussion_created(discussion, [admin.email])
      expect_clean(mail.body.decoded, "opening")
      expect_copyright_as_text(mail.body.decoded)
    end

    it "sanitizes a submitted proposal" do
      mail = UserMailer.proposal_submitted(proposal, [admin.email])
      expect(mail_part(mail, :html)).to include(escaped_title)
      expect_clean(mail_part(mail, :html), "rule_text", "body")
      expect_copyright_as_text(mail_part(mail, :html))
    end

    it "sanitizes a proposal in review" do
      mail = UserMailer.proposal_status_review(proposal, false, [admin.email])
      expect_clean(mail_part(mail, :html), "rule_text", "body")
      expect_copyright_as_text(mail_part(mail, :html))
    end

    it "sanitizes a revised proposal" do
      mail = UserMailer.proposal_revised(proposal.latest_revision, [admin.email])
      expect_clean(mail_part(mail, :html), "change_description", "rule_text", "body")
      expect_copyright_as_text(mail_part(mail, :html))
    end

    it "shows the title of a voting result as text" do
      mail = UserMailer.proposal_voting_result(proposal, true, [admin.email])
      expect(mail_part(mail, :html)).to include("Title: #{escaped_title}")
      expect(mail_part(mail, :html)).not_to include("<script>")
    end

    it "shows applicant comments as text, keeping line breaks" do
      user = FactoryBot.create(:user, comments: "#{script}\nsecond line")
      mail = UserMailer.new_committee_applicant(user, [admin.email])
      expect(mail_part(mail, :html)).to include("#{escaped_script}<br>second line")
    end

    it "shows a mass e-mail as text, keeping line breaks" do
      mail = UserMailer.mass_email([committee.id], "Subject", "#{script}\nsecond line", admin.email)
      expect(mail_part(mail, :html)).to include("#{escaped_script}<br>second line")
    end

    it "writes plain text mail without HTML codes" do
      proposal.latest_revision.update!(body: "<p>Fish &amp; \"chips\" &lt;hot&gt;</p>")
      mail = UserMailer.proposal_status_review(proposal, false, [admin.email])
      expect(mail_part(mail, :text)).to include("Fish & \"chips\" <hot>")
    end

    it "writes the copyright in plain text mail as it was typed" do
      typed = %(Tom & Jerry's "Club" <est. 1984> &amp; friends)
      rulebook.update!(copyright: typed)
      mail = UserMailer.proposal_status_review(proposal, false, [admin.email])
      expect(mail_part(mail, :text)).to include("copyright #{typed}")
    end
  end
end
