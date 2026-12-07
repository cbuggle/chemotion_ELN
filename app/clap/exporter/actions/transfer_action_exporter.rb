# frozen_string_literal: true

module Clap
  module Exporter
    module Actions
      class TransferActionExporter < Clap::Exporter::Actions::Base
        private

        def action_type_attributes
          {
            transfer: Clap::ReactionProcessAction::ActionTransfer.new(
              sample: sample,
              source_reaction_step_id: workup['source_step_id'],
              target_reaction_step_id: workup['target_step_id'],
              amount: amount,
              percentage: percentage,
            ),
            vessel_template: vessel_template
          }
        end

        def sample
          Clap::Exporter::Samples::SampleInActionExporter.new(@action).to_clap
        end

        def amount
          Metrics::AmountExporter.new(workup['target_amount']).to_clap
        end

        def percentage
          # percentage as fraction of the original sample amount (piggybacked from frontend onto workup.target_amount).
          percentage_workup = { value: workup.dig('target_amount', 'percentage'), unit: 'PERCENT' }.stringify_keys
          Metrics::Amounts::PercentageExporter.new(percentage_workup).to_clap
        end

        def vessel_template
          # This is just not very good.
          # We need to determine the vesselTemplate used in the TRANSFER by the origin.
          # Origin is the ReactionProcess (aka "SampleProcess") when only sample_id is set.
          # Its the source ReactionProcessAction (aka "SAVE) when sample_id and source_step_id are set.
          # And it's the source ReactionProcessStep (aka "transfer Step result") when only source_step_id.
          #
          # This "control flow by side effects" has sort of historically grown and got bad when we introduced the
          # SampleProcess only recently, also the TRANSFER export was originally designed to not export a vessel
          # as the vessel was meant to be specified implicitly.
          # We should probably introduce some explicit flag that specifies which source/ which vessel to use, similiar
          # to the automation_status which is set to "DEPENDS_ON_STEP" or "DEPENDS_ON_ACTIVITY".
          # This needs to be done in sync with the Frontend, so we stick to this quick and dirty for today.
          # cbuggle, 07.12.2026

          sample_id = workup.dig('sample_id')
          source_step_id = workup.dig('source_step_id')

          if sample_id && source_step_id
            origin_step = ::ReactionProcessEditor::ReactionProcessStep.find(source_step_id)

            origin = origin_step.reaction_process_activities.find { |action|
              action.activity_name == "SAVE" && action.workup['sample_id'] == sample_id
            }
          elsif sample_id
            origin = @action.reaction_process
          elsif source_step_id
            origin = ::ReactionProcessEditor::ReactionProcessStep.find(source_step_id)
          end

          Vessels::ReactionProcessVesselableExporter.new(origin.reaction_process_vessel).to_clap
        end
      end
    end
  end
end
