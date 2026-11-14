# frozen_string_literal: true

module Usecases
  module ReactionProcessEditor
    module OntologyDeviceMethods
      class CreateOrUpdate
        def self.execute!(ontology:, device_methods_params:)
          params = device_methods_params.map { |method_params| method_params.to_h.with_indifferent_access }
          retained_ids = params.filter_map { |method_params| method_params[:id].presence }

          ::ReactionProcessEditor::OntologyDeviceMethod.transaction do
            ontology.device_methods.where.not(id: retained_ids).update_all(active: false)

            params.each do |method_params|
              method = if method_params[:id].present?
                         ontology.device_methods.find(method_params.delete(:id))
                       else
                         ontology.device_methods.build
                       end

              method.update!(method_params)
            end
          end
        end
      end
    end
  end
end
