# frozen_string_literal: true
require 'spec_helper'

describe Caracal::Renderers::DocumentRenderer do
  let(:w)   { 'http://schemas.openxmlformats.org/wordprocessingml/2006/main' }
  let(:doc) { Caracal::Document.new }

  subject(:xml) { Nokogiri::XML(described_class.render(doc)) }

  describe 'root element' do
    it 'produces a w:document root node' do
      expect(xml.root.name).to eq 'document'
      expect(xml.root.namespace.href).to eq w
    end

    it 'contains a w:body' do
      expect(xml.xpath('//w:body', 'w' => w)).not_to be_empty
    end
  end

  describe 'page settings' do
    it 'renders w:pgSz inside w:sectPr' do
      expect(xml.at_xpath('//w:sectPr/w:pgSz', 'w' => w)).not_to be_nil
    end

    it 'renders w:pgMar inside w:sectPr' do
      expect(xml.at_xpath('//w:sectPr/w:pgMar', 'w' => w)).not_to be_nil
    end
  end

  describe 'paragraph rendering' do
    before { doc.p 'Hello world' }

    it 'renders a w:p node in the body' do
      expect(xml.xpath('//w:body/w:p', 'w' => w).size).to be >= 1
    end

    it 'renders the text content in a w:t node' do
      texts = xml.xpath('//w:body//w:t', 'w' => w).map(&:text)
      expect(texts).to include('Hello world')
    end
  end

  describe 'formatted paragraph' do
    before { doc.p 'Bold text', bold: true }

    it 'renders a w:b element inside w:rPr' do
      bold_nodes = xml.xpath('//w:body//w:r/w:rPr/w:b', 'w' => w)
      expect(bold_nodes).not_to be_empty
    end
  end

  describe 'heading rendering' do
    before { doc.h1 'Chapter One' }

    it 'renders a paragraph with Heading1 style' do
      style_node = xml.at_xpath("//w:body//w:p/w:pPr/w:pStyle[@w:val='Heading1']", 'w' => w)
      expect(style_node).not_to be_nil
    end

    it 'renders the heading text' do
      texts = xml.xpath('//w:body//w:t', 'w' => w).map(&:text)
      expect(texts).to include('Chapter One')
    end
  end

  describe 'multiple runs' do
    before do
      doc.p do
        text 'Part one', bold: true
        text ' part two', italic: true
      end
    end

    it 'renders two w:r run nodes' do
      runs = xml.xpath('//w:body//w:p/w:r', 'w' => w)
      expect(runs.size).to be >= 2
    end
  end

  describe 'table rendering' do
    before { doc.table [['Cell A', 'Cell B'], ['Cell C', 'Cell D']] }

    it 'renders a w:tbl node' do
      expect(xml.at_xpath('//w:body/w:tbl', 'w' => w)).not_to be_nil
    end

    it 'renders the correct number of rows' do
      rows = xml.xpath('//w:body/w:tbl/w:tr', 'w' => w)
      expect(rows.size).to eq 2
    end

    it 'renders cell text' do
      texts = xml.xpath('//w:body/w:tbl//w:t', 'w' => w).map(&:text)
      expect(texts).to include('Cell A', 'Cell B', 'Cell C', 'Cell D')
    end
  end

  describe 'horizontal rule rendering' do
    before { doc.hr }

    it 'renders a w:pBdr node' do
      expect(xml.at_xpath('//w:body//w:pBdr', 'w' => w)).not_to be_nil
    end
  end
end
