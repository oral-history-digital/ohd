# Resolves upload speaker labels on detached copies, preserving saved designations.
class TranscriptImportContributions
  # Applies file-label overrides to copies of this interview's contributions.
  #
  # @param interview [Interview] Destination interview
  # @param attributes [Hash, nil] Temporary speaker mappings keyed by form index
  # @return [Array<Contribution>] Detached contribution copies with upload labels
  # @raise [ActiveRecord::RecordNotFound] If a mapping targets another interview's contribution
  def self.resolve(interview, attributes)
    contributions = interview.contributions.reload.map do |contribution|
      contribution.dup.tap { |copy| copy.id = contribution.id }
    end
    (attributes || {}).each_value do |values|
      contribution = contributions.find { |record| record.id.to_s == values[:id].to_s }
      raise ActiveRecord::RecordNotFound, 'Contribution not found in the destination interview' unless contribution

      contribution.speaker_designation = values[:speaker_designation]
    end
    contributions
  end
end
