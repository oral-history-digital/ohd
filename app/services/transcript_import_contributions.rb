# frozen_string_literal: true

# Resolves upload speaker labels on detached copies, preserving saved designations.
class TranscriptImportContributions
  # Builds this upload's speaker lookup from the contributor form.
  # Selecting a file label maps that person; "Choose…" leaves them out of the lookup.
  # For people without a submitted mapping, match file labels against their saved designation or
  # calculated initials. All mappings are temporary; saved designations are never changed.
  #
  # @param interview [Interview] Destination interview
  # @param form_mappings [Hash, nil] Contributor form entries keyed by form index
  # @return [Array<Contribution>] Detached contribution copies with upload labels
  # @raise [ActiveRecord::RecordNotFound] If a mapping targets another interview's contribution
  def self.resolve(interview, form_mappings)
    contributions = interview.contributions.reload.map do |contribution|
      contribution.dup.tap { |copy| copy.id = contribution.id }
    end
    person_ids_in_form = []
    selected_contribution_ids = []
    (form_mappings || {}).each_value do |values|
      contribution = contributions.find { |record| record.id.to_s == values[:id].to_s }
      raise ActiveRecord::RecordNotFound, 'Contribution not found in the destination interview' unless contribution

      next unless values.key?(:speaker_designation)

      person_ids_in_form << contribution.person_id
      next if values[:speaker_designation].blank?

      contribution.speaker_designation = values[:speaker_designation]
      selected_contribution_ids << contribution.id
    end
    # Another contribution role must not restore a deselected speaker mapping.
    contributions.reject do |contribution|
      person_ids_in_form.include?(contribution.person_id) && !selected_contribution_ids.include?(contribution.id)
    end
  end
end
