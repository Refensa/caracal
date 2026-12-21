# frozen_string_literal: true
require 'caracal/core/models/list_model'
require 'caracal/errors'


module Caracal
  module Core
    
    # This module encapsulates all the functionality related to adding
    # horizontal rules to the document.
    #
    module Lists
      def self.included(base)
        base.class_eval do
          
          #-------------------------------------------------------------
          # Public Methods
          #-------------------------------------------------------------
          
          #============== ATTRIBUTES ==========================
          
          def ol(**options, &block)
            options[:type]  = :ordered
            options[:level] = 0

            model = Caracal::Core::Models::ListModel.new(**options, &block)
            if model.valid?
              contents << model
            else
              raise Caracal::Errors::InvalidModelError, 'Ordered lists require at least one list item.'
            end
            model
          end
          
          def ul(**options, &block)
            options[:type]  = :unordered
            options[:level] = 0

            model = Caracal::Core::Models::ListModel.new(**options, &block)
            if model.valid?
              contents << model
            else
              raise Caracal::Errors::InvalidModelError, 'Unordered lists require at least one list item.'
            end
            model
          end
          
          
          #============== GETTERS ==========================
          
          def toplevel_lists
            @toplevel_lists ||= []
          end
          
        end
      end
    end
    
  end
end