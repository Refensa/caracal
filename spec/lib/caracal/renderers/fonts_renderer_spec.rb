# frozen_string_literal: true
require 'spec_helper'

describe Caracal::Renderers::FontsRenderer do
  let(:doc) { Caracal::Document.new }

  subject(:xml) do
    Nokogiri::XML(described_class.render(doc))
  end

  let(:w) { 'http://schemas.openxmlformats.org/wordprocessingml/2006/main' }

  describe 'root element' do
    it 'produces a w:fonts root node' do
      expect(xml.root.name).to eq 'fonts'
      expect(xml.root.namespace.href).to eq w
    end
  end

  describe 'default fonts' do
    it 'renders a w:font node for each registered font' do
      names = xml.xpath('//w:font/@w:name', 'w' => w).map(&:value)
      expect(names).to include('Arial', 'Trebuchet MS')
    end

    it 'renders one node per font' do
      nodes = xml.xpath('//w:font', 'w' => w)
      expect(nodes.size).to eq doc.fonts.size
    end
  end

  describe 'custom font' do
    before { doc.font(name: 'Palatino') }

    it 'includes the custom font in the output' do
      names = xml.xpath('//w:font/@w:name', 'w' => w).map(&:value)
      expect(names).to include('Palatino')
    end
  end
end
