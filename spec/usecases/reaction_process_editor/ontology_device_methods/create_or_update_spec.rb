# frozen_string_literal: true

require 'rails_helper'

describe Usecases::ReactionProcessEditor::OntologyDeviceMethods::CreateOrUpdate do
  describe '.execute!' do
    subject(:execute) do
      described_class.execute!(ontology: ontology, device_methods_params: device_methods_params)
    end

    let(:ontology) { create(:ontology) }
    let!(:existing_method) { create(:ontology_device_method, ontology: ontology, label: 'Existing method') }
    let!(:omitted_method) { create(:ontology_device_method, ontology: ontology, label: 'Omitted method') }
    let(:device_methods_params) do
      [
        { id: existing_method.id, label: 'Updated method' },
        { label: 'New method' },
      ]
    end

    it 'retains a method identified by id' do
      execute

      expect(ontology.device_methods.reload).to include(existing_method)
    end

    it 'updates a retained method' do
      execute

      expect(existing_method.reload.label).to eq('Updated method')
    end

    it 'creates a method without an id' do
      expect { execute }.to change {
        ontology.device_methods.where(label: 'New method').count
      }.from(0).to(1)
    end

    it 'keeps an omitted method' do
      execute

      expect(ReactionProcessEditor::OntologyDeviceMethod.exists?(omitted_method.id)).to be(true)
    end

    it 'deactivates an omitted method' do
      expect { execute }.to change { omitted_method.reload.active }.from(true).to(false)
    end

    it 'does not change the id of an omitted method' do
      expect { execute }.not_to change { omitted_method.reload.id }
    end

    it 'rejects an id belonging to another ontology' do
      foreign_method = create(:ontology_device_method)
      params = [{ id: foreign_method.id, label: 'Foreign method' }]

      expect {
        described_class.execute!(ontology: ontology, device_methods_params: params)
      }.to raise_error(ActiveRecord::RecordNotFound)
    end

    it 'does not deactivate methods when an id belongs to another ontology' do
      foreign_method = create(:ontology_device_method)
      params = [{ id: foreign_method.id, label: 'Foreign method' }]

      expect {
        described_class.execute!(ontology: ontology, device_methods_params: params)
      }.to raise_error(ActiveRecord::RecordNotFound)
        .and(not_change { ontology.device_methods.reload.pluck(:id, :active) })
    end
  end
end
