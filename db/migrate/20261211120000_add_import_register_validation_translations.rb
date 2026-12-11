# frozen_string_literal: true

# Adds a blocking edit-table diagnostic for invalid or foreign register links.
class AddImportRegisterValidationTranslations < ActiveRecord::Migration[8.1]
  # Stores localized register-link validation messages.
  # @return [void]
  def up
    # rubocop:disable Style/FormatStringToken -- Shared runtime interpolation syntax.
    translations = {
      en: 'These register-link IDs do not identify an entry in this project: %{ids}. ' \
          'Correct the IDs or remove the links from the file.',
      de: 'Diese IDs der Registerverknüpfungen gehören zu keinem Eintrag in diesem Projekt: %{ids}. ' \
          'Korrigieren Sie die IDs oder entfernen Sie die Verknüpfungen aus der Datei.'
    }
    TranslationValue.create_or_update_for_key('import_validation.registry.entries_not_found', translations)
    # rubocop:enable Style/FormatStringToken
  end

  # Removes the register-link diagnostic.
  # @return [void]
  def down
    TranslationValue.where(key: 'import_validation.registry.entries_not_found').destroy_all
  end
end
