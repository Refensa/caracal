# frozen_string_literal: true
require 'spec_helper'

describe Caracal::Renderers::StylesRenderer do
  let(:doc) { Caracal::Document.new }

  subject(:xml) do
    Nokogiri::XML(described_class.render(doc))
  end

  let(:w) { 'http://schemas.openxmlformats.org/wordprocessingml/2006/main' }

  describe 'root element' do
    it 'produces a w:styles root node' do
      expect(xml.root.name).to eq 'styles'
    end
  end

  describe 'document defaults' do
    it 'includes a docDefaults block' do
      expect(xml.xpath('//w:docDefaults', 'w' => w)).not_to be_empty
    end

    it 'sets a default font in rPrDefault' do
      font_nodes = xml.xpath('//w:docDefaults/w:rPrDefault//w:rFonts', 'w' => w)
      expect(font_nodes).not_to be_empty
    end
  end

  describe 'default paragraph style' do
    let(:default_style) { doc.default_style }

    it 'renders a w:default paragraph style node' do
      node = xml.at_xpath("//w:style[@w:styleId='#{default_style.style_id}']", 'w' => w)
      expect(node).not_to be_nil
      expect(node['w:default']).to eq '1'
    end
  end

  describe 'heading styles' do
    it 'renders a node for each heading style' do
      %w(Heading1 Heading2 Heading3 Heading4 Heading5 Heading6).each do |id|
        node = xml.at_xpath("//w:style[@w:styleId='#{id}']", 'w' => w)
        expect(node).not_to be_nil, "Expected style node for #{id}"
      end
    end
  end

  describe 'table styles' do
    it 'renders the DefaultTable style' do
      node = xml.at_xpath("//w:style[@w:styleId='DefaultTable']", 'w' => w)
      expect(node).not_to be_nil
      expect(node['w:type']).to eq 'table'
    end
  end

  describe 'custom style' do
    before { doc.style(id: 'CustomStyle', name: 'custom style', font: 'Arial', size: 24) }

    it 'renders the custom style node' do
      node = xml.at_xpath("//w:style[@w:styleId='CustomStyle']", 'w' => w)
      expect(node).not_to be_nil
    end

    it 'renders the custom style name' do
      node = xml.at_xpath("//w:style[@w:styleId='CustomStyle']/w:name", 'w' => w)
      expect(node['w:val']).to eq 'custom style'
    end

    it 'renders the font' do
      node = xml.at_xpath("//w:style[@w:styleId='CustomStyle']//w:rFonts", 'w' => w)
      expect(node['w:ascii']).to eq 'Arial'
    end

    it 'renders the size' do
      node = xml.at_xpath("//w:style[@w:styleId='CustomStyle']//w:sz", 'w' => w)
      expect(node['w:val'].to_i).to eq 24
    end
  end
end
