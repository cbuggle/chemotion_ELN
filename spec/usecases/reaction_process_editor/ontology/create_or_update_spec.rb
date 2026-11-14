# frozen_string_literal: true

require 'rails_helper'

describe Usecases::ReactionProcessEditor::Ontology::CreateOrUpdate do
  describe '.execute!' do
    subject(:execute) { described_class.execute!(ontology_params: ontology_params) }

    let(:ontology_params) do
      {
        ontology_id: 'CHMO:0000003',
        label: 'Initial label',
        ontology_type: 'device',
        roles: {},
        active: true,
      }
    end

    it 'creates an ontology' do
      expect { execute }.to change(ReactionProcessEditor::Ontology, :count).by(1)
    end

    it 'updates an existing ontology' do
      ReactionProcessEditor::Ontology.create!(ontology_params.merge(label: 'Old label'))

      execute

      expect(ReactionProcessEditor::Ontology.find_by(ontology_id: 'CHMO:0000003').label).to eq('Initial label')
    end

    context 'when device_methods are omitted' do
      let!(:ontology) { create(:ontology, ontology_id: ontology_params[:ontology_id]) }
      let!(:device_method) { create(:ontology_device_method, ontology: ontology) }

      it 'keeps existing device methods' do
        expect { execute }.not_to change { ontology.device_methods.reload.ids }
      end
    end

    context 'when device_methods are provided' do
      let!(:ontology) { create(:ontology, ontology_id: 'CHMO:0000003') }
      let!(:retained_method) { create(:ontology_device_method, ontology: ontology, label: 'Old label') }
      let!(:omitted_method) { create(:ontology_device_method, ontology: ontology, label: 'Omitted method') }
      let(:device_method_params) do
        {
          id: retained_method.id,
          label: 'Updated method',
          detectors: ['PDA'],
          active: false,
        }
      end
      let(:ontology_params) do
        super().merge(
          device_methods: [device_method_params, { label: 'New method', active: true }],
        )
      end

      it 'keeps the existing method identified by id' do
        execute

        expect(ontology.device_methods.reload).to include(retained_method)
      end

      it 'updates the existing method attributes' do
        execute

        expect(retained_method.reload.attributes.slice('label', 'detectors', 'active')).to eq(
          'label' => 'Updated method', 'detectors' => ['PDA'], 'active' => false,
        )
      end

      it 'creates methods without an id' do
        expect { execute }.to change {
          ontology.device_methods.where(label: 'New method').count
        }.from(0).to(1)
      end

      it 'keeps methods omitted from the params' do
        execute

        expect(ReactionProcessEditor::OntologyDeviceMethod.exists?(omitted_method.id)).to be(true)
      end

      it 'deactivates methods omitted from the params' do
        expect { execute }.to change { omitted_method.reload.active }.from(true).to(false)
      end
    end

    context 'when device_methods are empty' do
      let!(:ontology) { create(:ontology, ontology_id: ontology_params[:ontology_id]) }
      let!(:device_method) { create(:ontology_device_method, ontology: ontology) }
      let(:ontology_params) { super().merge(device_methods: []) }

      it 'keeps every existing device method' do
        expect { execute }.not_to change { ontology.device_methods.reload.ids }
      end

      it 'deactivates every existing device method' do
        expect { execute }.to change { device_method.reload.active }.from(true).to(false)
      end
    end

    context 'when a device method is invalid' do
      let!(:ontology) { create(:ontology, ontology_id: ontology_params[:ontology_id], label: 'Old ontology label') }
      let(:ontology_params) { super().merge(device_methods: [{ label: '' }]) }

      it 'rolls back the ontology update' do
        expect { execute }.to raise_error(ActiveRecord::RecordInvalid)

        expect(ontology.reload.label).to eq('Old ontology label')
      end

      it 'does not create a device method' do
        expect { execute }.to raise_error(ActiveRecord::RecordInvalid)
          .and(not_change(ReactionProcessEditor::OntologyDeviceMethod, :count))
      end
    end
  end
end
