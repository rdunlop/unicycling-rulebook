require 'spec_helper'

describe ApplicationHelper, type: :helper do
  describe "#editor_html" do
    it "keeps the formatting the editor and older content use" do
      html = [
        '<h1>a</h1><h2>b</h2><h3>c</h3><h4>d</h4><h5>e</h5><h6>f</h6>',
        '<p><strong>a</strong><b>b</b><em>c</em><i>d</i><u>e</u><s>f</s><strike>g</strike>',
        '<del datetime="2020-01-01">h</del><ins cite="https://example.com">i</ins><br></p>',
        '<ul><li>a</li></ul><ol start="3" type="a"><li>b</li></ol><blockquote>c</blockquote>',
        '<p><a href="https://example.com" title="t" target="_blank" rel="noopener" class="c">link</a></p>',
        '<p><font color="#ff0000" size="2">a</font><span style="color:#ff0000;text-decoration:underline;">b</span></p>',
        '<table><thead><tr><th colspan="2">a</th></tr></thead><tbody><tr><td rowspan="2">b</td></tr></tbody></table>'
      ].join

      expect(helper.editor_html(html)).to eq(html)
    end

    it "removes scripts along with their contents" do
      expect(helper.editor_html("a<script>unwanted()</script><style>p {}</style>b")).to eq("ab")
    end

    it "removes event and data attributes" do
      html = '<p onclick="x()" onmouseover="x()" data-method="delete" data-remote="true">a</p>'
      expect(helper.editor_html(html)).to eq("<p>a</p>")
    end

    it "removes javascript links" do
      html = '<a href="javascript:x()">a</a><a href=" JaVaScRiPt&#x09;:x()">b</a>'
      expect(helper.editor_html(html)).to eq("<a>a</a><a>b</a>")
    end

    it "removes embedded content and forms" do
      expect(helper.editor_html('<iframe src="//example.com"></iframe><form><input></form><img src="x">a')).to eq("a")
    end

    it "removes every form and media tag but keeps the text inside" do
      ApplicationHelper::FORM_AND_MEDIA_TAGS.each do |tag|
        expect(helper.editor_html("<p>a</p><#{tag}>")).to eq("<p>a</p>"), "expected <#{tag}> to be removed"
      end
      expect(helper.editor_html('<form action="//example.com"><button>a</button></form>')).to eq("a")
    end

    it "removes svg and mathml" do
      expect(helper.editor_html('<svg onload="x()"><style>p {}</style></svg><math><mi>a</mi></math>b')).not_to match(/<|onload|p \{\}/)
    end

    it "removes unsafe css" do
      html = '<p style="color:red;position:fixed;background:url(//example.com/a.png)">a</p>'
      expect(helper.editor_html(html)).to eq('<p style="color:red;">a</p>')
    end

    it "handles a blank value" do
      expect(helper.editor_html(nil)).to eq("")
    end

    it "shows text it cannot parse safely as text" do
      html = "#{'<div>' * 1000}a"
      expect(helper.editor_html(html)).to start_with("&lt;div&gt;")
    end
  end
end
