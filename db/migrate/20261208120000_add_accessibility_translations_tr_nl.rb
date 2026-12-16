class AddAccessibilityTranslationsTrNl < ActiveRecord::Migration[8.0]
  TRANSLATIONS = {
    'accessibility' => {
      tr: 'Erişilebilirlik',
      nl: 'Toegankelijkheid',
    },
  }.freeze

  def up
    TRANSLATIONS.each do |key, translations|
      TranslationValue.create_or_update_for_key(key, translations)
    end
  end

  def down
    TRANSLATIONS.each_key do |key|
      translation_value = TranslationValue.find_by(key: key)
      next unless translation_value

      translation_value.translations.where(locale: %w(tr nl)).destroy_all
    end
  end
end
