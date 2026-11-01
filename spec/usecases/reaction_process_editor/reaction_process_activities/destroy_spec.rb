# frozen_string_literal: true

RSpec.describe Usecases::ReactionProcessEditor::ReactionProcessActivities::Destroy do
  subject(:destroy_activity) do
    described_class.execute!(activity: deleting_activity)
  end

  let!(:process_step) { create_default(:reaction_process_step) }
  let!(:existing_activities) { create_list(:reaction_process_activity, 4) }
  let!(:deleting_activity) { existing_activities[2] }

  it 'deletes action' do
    expect { destroy_activity }.to change {
                                     ReactionProcessEditor::ReactionProcessActivity.exists?(deleting_activity.id)
                                   }.to(false)
  end

  it 'updates siblings positions' do
    expect { destroy_activity }.to change {
                                     process_step.reload.reaction_process_activities.order(:position).map(&:position)
                                   }
      .from((0..3).to_a)
      .to((0..2).to_a)
  end

  it 'reorders siblings' do
    expect { destroy_activity }.to change { process_step.reload.reaction_process_activities.order(:position) }.from(
      existing_activities,
    ).to(
      [existing_activities[0], existing_activities[1], existing_activities[3]],
    )
  end

  context 'when destroying the activity fails' do
    before do
      allow(deleting_activity).to receive(:destroy!).and_raise(ActiveRecord::RecordNotDestroyed)
    end

    it 'raises an error' do
      expect { destroy_activity }.to raise_error(ActiveRecord::RecordNotDestroyed)
    end

    it 'retains the activity' do
      destroy_activity
    rescue ActiveRecord::RecordNotDestroyed
      expect(ReactionProcessEditor::ReactionProcessActivity.exists?(deleting_activity.id)).to be(true)
    end

    it 'rolls back sibling positions' do
      destroy_activity
    rescue ActiveRecord::RecordNotDestroyed
      expect(process_step.reload.reaction_process_activities.order(:position).map(&:position)).to eq((0..3).to_a)
    end
  end
end
