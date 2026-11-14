# frozen_string_literal: true

module Usecases
  module ReactionProcessEditor
    module Ontology
      class CreateOrUpdate
        def self.execute!(ontology_params:)
          params = ontology_params.to_h.with_indifferent_access
          device_methods_params = params.delete(:device_methods)
          ontology = ::ReactionProcessEditor::Ontology.find_or_initialize_by(ontology_id: params[:ontology_id])

          ::ReactionProcessEditor::Ontology.transaction do
            ontology.update!(params)
            OntologyDeviceMethods::CreateOrUpdate.execute!(ontology: ontology,
                                                           device_methods_params: device_methods_params) \
              unless device_methods_params.nil?
          end

          ontology
        end
      end
    end
  end
end
