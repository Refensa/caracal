require 'spec_helper'

# Ruby 3 separates positional Hash arguments from keyword arguments. Callers
# written for Ruby 2 pass an options Hash positionally, e.g.
#
#   p 'text', { align: :center }
#
# These specs pin down that every DSL method and model initializer still
# accepts that style and produces exactly the same result as keyword style.
describe 'positional options hash compatibility' do

  # Recursively snapshot an object's state so two independently built models
  # can be compared by value.
  def snapshot(obj)
    case obj
    when Array then obj.map { |o| snapshot(o) }
    when Hash  then obj.transform_values { |v| snapshot(v) }
    when String, Symbol, Numeric, true, false, nil then obj
    when Proc  then :proc
    else
      [obj.class, obj.instance_variables.sort.map { |v| [v, snapshot(obj.instance_variable_get(v))] }]
    end
  end

  def new_doc
    Caracal::Document.new('positional_hash.docx')
  end

  # Builds the same document twice (hash style vs keyword style) and compares.
  def self.same_document(description, &spec)
    it description do
      hash_doc = new_doc
      kw_doc   = new_doc
      instance_exec(hash_doc, :hash, &spec)
      instance_exec(kw_doc,   :kw,   &spec)
      expect(snapshot(hash_doc.contents)).to eq(snapshot(kw_doc.contents))
      expect(hash_doc.contents).not_to be_empty
    end
  end

  # Same idea for model initializers.
  def self.same_model(description, &builder)
    it description do
      expect(snapshot(instance_exec(:hash, &builder))).to eq(snapshot(instance_exec(:kw, &builder)))
    end
  end

  describe 'document-level DSL' do
    same_document('p(content, {options})') do |d, style|
      style == :hash ? d.p('x', { align: :center, color: '333333' }) : d.p('x', align: :center, color: '333333')
    end

    same_document('p({options}) with a block') do |d, style|
      style == :hash ? d.p({ align: :right }) { text 'x' } : d.p(align: :right) { text 'x' }
    end

    same_document('h1(content, {options})') do |d, style|
      style == :hash ? d.h1('x', { align: :center }) : d.h1('x', align: :center)
    end

    same_document('hr({options})') do |d, style|
      style == :hash ? d.hr({ size: 4, color: 'ff0000' }) : d.hr(size: 4, color: 'ff0000')
    end

    same_document('table(data, {options})') do |d, style|
      style == :hash ? d.table([['a', 'b']], { border_size: 2 }) : d.table([['a', 'b']], border_size: 2)
    end

    same_document('ol({options}) and ul({options})') do |d, style|
      if style == :hash
        d.ol({ }) { li 'a' }
        d.ul({ }) { li 'b' }
      else
        d.ol { li 'a' }
        d.ul { li 'b' }
      end
    end

    same_document('page_numbers(show, {options})') do |d, style|
      style == :hash ? d.page_numbers(true, { align: :left }) : d.page_numbers(true, align: :left)
      d.p 'x'
    end

    same_document('bookmark_start/bookmark_end({options})') do |d, style|
      d.p do
        if style == :hash
          bookmark_start({ id: 'b1', name: 'one' })
          bookmark_end({ id: 'b1' })
        else
          bookmark_start(id: 'b1', name: 'one')
          bookmark_end(id: 'b1')
        end
      end
    end

    it 'font({options}) registers the same font' do
      a = new_doc; b = new_doc
      a.font({ name: 'Garamond' })
      b.font(name: 'Garamond')
      expect(snapshot(a.fonts)).to eq(snapshot(b.fonts))
    end

    it 'style({options}) registers the same style' do
      a = new_doc; b = new_doc
      a.style({ id: 'dummy', name: 'Dummy', size: 30 })
      b.style(id: 'dummy', name: 'Dummy', size: 30)
      expect(snapshot(a.styles)).to eq(snapshot(b.styles))
    end

    it 'list_style, namespace, page_size, page_margins accept a Hash' do
      a = new_doc; b = new_doc
      a.list_style({ type: :ordered, level: 9, format: 'decimal', value: '%1.' })
      a.namespace({ prefix: 'zz', href: 'http://example.com/zz' })
      a.page_size({ width: 10000, height: 12000 })
      a.page_margins({ top: 100, bottom: 100, left: 100, right: 100 })
      b.list_style(type: :ordered, level: 9, format: 'decimal', value: '%1.')
      b.namespace(prefix: 'zz', href: 'http://example.com/zz')
      b.page_size(width: 10000, height: 12000)
      b.page_margins(top: 100, bottom: 100, left: 100, right: 100)
      expect(snapshot(a.list_styles)).to eq(snapshot(b.list_styles))
      expect(snapshot(a.namespaces)).to eq(snapshot(b.namespaces))
      expect(snapshot(a.page_width)).to eq(snapshot(b.page_width))
      expect(snapshot(a.page_margin_top)).to eq(snapshot(b.page_margin_top))
    end

    it 'custom_property({options}) and relationship({options}) accept a Hash' do
      a = new_doc; b = new_doc
      a.custom_property({ name: 'k', value: 'v' })
      a.relationship({ target: 'new.gif', type: :image })
      b.custom_property(name: 'k', value: 'v')
      b.relationship(target: 'new.gif', type: :image)
      expect(snapshot(a.custom_props)).to eq(snapshot(b.custom_props))
      expect(snapshot(a.relationships.last)).to eq(snapshot(b.relationships.last))
    end

    it 'img(url, {options}) accepts a Hash' do
      a = new_doc; b = new_doc
      a.img('http://example.com/a.png', { width: 10, height: 10 })
      b.img('http://example.com/a.png', width: 10, height: 10)
      expect(snapshot(a.contents)).to eq(snapshot(b.contents))
    end
  end

  describe 'paragraph-level DSL' do
    same_model('text(content, {options})') do |style|
      Caracal::Core::Models::ParagraphModel.new { style == :hash ? text('x', { bold: true }) : text('x', bold: true) }
    end

    same_model('link(content, href, {options})') do |style|
      Caracal::Core::Models::ParagraphModel.new do
        style == :hash ? link('a', 'http://example.com', { bold: true }) : link('a', 'http://example.com', bold: true)
      end
    end
  end

  describe 'model initializers' do
    same_model('ParagraphModel.new({options})') do |style|
      style == :hash ? Caracal::Core::Models::ParagraphModel.new({ content: 'x', align: :center }) :
                       Caracal::Core::Models::ParagraphModel.new(content: 'x', align: :center)
    end

    same_model('TextModel.new({options})') do |style|
      style == :hash ? Caracal::Core::Models::TextModel.new({ content: 'x', bold: true }) :
                       Caracal::Core::Models::TextModel.new(content: 'x', bold: true)
    end

    same_model('TableModel.new({options})') do |style|
      style == :hash ? Caracal::Core::Models::TableModel.new({ data: [['a']], border_size: 3 }) :
                       Caracal::Core::Models::TableModel.new(data: [['a']], border_size: 3)
    end

    same_model('TableCellModel.new({options})') do |style|
      style == :hash ? Caracal::Core::Models::TableCellModel.new({ content: 'a', background: 'ff0000' }) :
                       Caracal::Core::Models::TableCellModel.new(content: 'a', background: 'ff0000')
    end

    same_model('FontModel / StyleModel / MarginModel / BorderModel .new({options})') do |style|
      m = Caracal::Core::Models
      if style == :hash
        [m::FontModel.new({ name: 'Arial' }), m::StyleModel.new({ id: 'x', name: 'X' }),
         m::MarginModel.new({ top: 1, bottom: 2, left: 3, right: 4 }), m::BorderModel.new({ color: '000000', size: 4 })]
      else
        [m::FontModel.new(name: 'Arial'), m::StyleModel.new(id: 'x', name: 'X'),
         m::MarginModel.new(top: 1, bottom: 2, left: 3, right: 4), m::BorderModel.new(color: '000000', size: 4)]
      end
    end

    same_model('ListModel / ListItemModel / ListStyleModel / PageSizeModel / PageNumberModel .new({options})') do |style|
      m = Caracal::Core::Models
      if style == :hash
        [m::ListModel.new({ type: :ordered, level: 0 }), m::ListItemModel.new({ content: 'a', type: :ordered, level: 0 }),
         m::ListStyleModel.new({ type: :ordered, level: 1, format: 'decimal', value: '%1.' }),
         m::PageSizeModel.new({ width: 1, height: 2 }), m::PageNumberModel.new({ show: true })]
      else
        [m::ListModel.new(type: :ordered, level: 0), m::ListItemModel.new(content: 'a', type: :ordered, level: 0),
         m::ListStyleModel.new(type: :ordered, level: 1, format: 'decimal', value: '%1.'),
         m::PageSizeModel.new(width: 1, height: 2), m::PageNumberModel.new(show: true)]
      end
    end

    same_model('NamespaceModel / RelationshipModel / PageBreakModel / LinkModel .new({options})') do |style|
      m = Caracal::Core::Models
      if style == :hash
        [m::NamespaceModel.new({ prefix: 'a', href: 'b' }), m::RelationshipModel.new({ target: 'a.gif', type: :image, id: 1 }),
         m::PageBreakModel.new({ wrap: false }), m::LinkModel.new({ content: 'a', href: 'http://x' })]
      else
        [m::NamespaceModel.new(prefix: 'a', href: 'b'), m::RelationshipModel.new(target: 'a.gif', type: :image, id: 1),
         m::PageBreakModel.new(wrap: false), m::LinkModel.new(content: 'a', href: 'http://x')]
      end
    end
  end

  describe 'table helpers' do
    it 'TableModel#cell_style(cells, {options}) applies the same styles' do
      build = lambda do |style|
        table = Caracal::Core::Models::TableModel.new(data: [['a', 'b']])
        style == :hash ? table.cell_style(table.rows[0], { background: '00ff00' }) :
                         table.cell_style(table.rows[0], background: '00ff00')
        table
      end
      expect(snapshot(build.(:hash))).to eq(snapshot(build.(:kw)))
    end

    it 'TableCellModel#apply_styles({options}) applies the same styles' do
      a = Caracal::Core::Models::TableCellModel.new(content: 'a')
      b = Caracal::Core::Models::TableCellModel.new(content: 'a')
      a.apply_styles({ background: '00ff00' })
      b.apply_styles(background: '00ff00')
      expect(snapshot(a)).to eq(snapshot(b))
    end

    it 'cell_style does not mutate the caller\'s options, so every sibling cell gets the same styles' do
      [:hash, :kw].each do |style|
        opts  = { background: '00ff00', bold: true }
        table = Caracal::Core::Models::TableModel.new(data: [['a', 'b', 'c']])
        style == :hash ? table.cell_style(table.rows[0], opts) : table.cell_style(table.rows[0], **opts)

        expect(opts).to eq({ background: '00ff00', bold: true })
        expect(table.rows[0].map(&:cell_background)).to all(eq('00ff00'))
      end
    end

    it 'TableCellModel.new with content does not mutate the caller\'s options' do
      opts = { content: 'a', background: 'ff0000' }
      Caracal::Core::Models::TableCellModel.new(opts)
      Caracal::Core::Models::TableCellModel.new(**opts)
      expect(opts).to eq({ content: 'a', background: 'ff0000' })
    end

    it 'table border_* and margins accept a Hash' do
      a = Caracal::Core::Models::TableModel.new(data: [['a']])
      b = Caracal::Core::Models::TableModel.new(data: [['a']])
      a.border_top({ size: 9 })
      b.border_top(size: 9)
      expect(snapshot(a)).to eq(snapshot(b))

      ca = Caracal::Core::Models::TableCellModel.new(content: 'a')
      cb = Caracal::Core::Models::TableCellModel.new(content: 'a')
      ca.margins({ top: 5, bottom: 5, left: 5, right: 5 })
      cb.margins(top: 5, bottom: 5, left: 5, right: 5)
      expect(snapshot(ca)).to eq(snapshot(cb))
    end
  end

  describe 'keyword style keeps working' do
    it 'does not treat a Hash content/data argument specially' do
      doc = new_doc
      expect { doc.p 'x', align: :center }.not_to raise_error
      expect { doc.table [['a']], border_size: 1 }.not_to raise_error
    end
  end
end
