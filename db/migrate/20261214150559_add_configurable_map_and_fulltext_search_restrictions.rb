class AddConfigurableMapAndFulltextSearchRestrictions < ActiveRecord::Migration[8.1]
  def up
    add_column :projects, :show_references_wo_login_in_map_or_fulltext_search, :boolean, default: true, null: false
    TranslationValue.create_or_update_for_key(
      'activerecord.attributes.project.show_references_wo_login_in_map_or_fulltext_search',
      {
        de: 'Verknüpfungen zu Interviews ohne Anmeldung archivübergreifend in Karte oder Volltext-Suche anzeigen',
        en: 'Show references to interviews without login across archives in map or fulltext search',
        ru: 'Показы ссылок на интервью без входа в систему через архивы на карте или в полнотекстовом поиске',
        es: 'Mostrar referencias a entrevistas sin iniciar sesión en todos los archivos en el mapa o la búsqueda de texto completo',
        el: 'Εμφάνιση αναφορών σε συνεντεύξεις χωρίς σύνδεση σε όλα τα αρχεία στο χάρτη ή στην αναζήτηση πλήρους κειμένου',
        ar: 'عرض المراجع للمقابلات بدون تسجيل الدخول عبر الأرشيفات في الخريطة أو البحث النصي الكامل',
        uk: 'Показувати посилання на інтерв’ю без входу в систему через архіви на карті або у повнотекстовому пошуку',
        nl: 'Toon verwijzingen naar interviews zonder in te loggen in alle archieven op de kaart of in de volledige tekstzoekopdracht',
        tr: 'Harita veya tam metin aramasında arşivler arasında giriş yapmadan röportajlara referansları göster',
      }
    )
  end

  def down
    remove_column :projects, :show_references_wo_login_in_map_or_fulltext_search
    TranslationValue.where(key: 'projects.show_references_wo_login_in_map_or_fulltext_search').delete_all
  end
end
