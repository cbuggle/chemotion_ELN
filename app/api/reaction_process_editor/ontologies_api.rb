# frozen_string_literal: true

module ReactionProcessEditor
  class OntologiesAPI < Grape::API
    helpers StrongParamsHelpers

    rescue_from :all

    desc 'get Ontologies'
    get :ontologies do
      ontologies = ReactionProcessEditor::Ontology.includes(:device_methods).order(:ontology_id)

      { ontologies: ontologies.as_json(include: :device_methods) }
    end

    params do
      requires :ontology, type: Hash do
        requires :active, type: Boolean
        requires :ontology_id
        requires :ontology_type
        requires :label
        optional :name
        optional :link
        requires :roles, type: Hash
        optional :solvents, type: Array
        optional :detectors, type: Array
        optional :stationary_phase, type: Array
        optional :device_methods, type: Array do
          optional :id, type: String
          requires :label, type: String
          optional :detectors, type: Array
          optional :mobile_phase, type: Array
          optional :stationary_phase, type: Array
          optional :default_inject_volume, type: Hash
          optional :description, type: String
          optional :steps, type: Array
          optional :active, type: Boolean
        end
      end
    end
    desc 'Create or Update an Ontology'
    post :ontologies do
      Usecases::ReactionProcessEditor::Ontology::CreateOrUpdate.execute!(ontology_params: permitted_params[:ontology])
    end
  end
end
