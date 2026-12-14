module LatexHelper
  def latex_escape(text)
    LatexToPdf.escape_latex(text).html_safe
  end

  def interview_metadata_label_for_pdf(interview, attribute, locale)
    metadata_field = interview
      &.project
      &.metadata_fields
      &.find_by(source: 'Interview', name: attribute.to_s)

    custom_label = metadata_field&.label(locale)

    if custom_label.present?
      custom_label
    else
      TranslationValue.for("activerecord.attributes.interview.#{attribute}", locale)
    end
  end

  # Keep PDF date rendering in sync with app/javascript/modules/data/utils/toDateString.js.
  def interview_date_for_pdf(interview_date, locale: nil)
    value = interview_date.to_s.strip
    return '' if value.blank?

    parsed = parse_interview_date_for_pdf(value)
    return parsed unless parsed.is_a?(Date)

    if date_locale_for_pdf(locale) == 'en-US'
      "#{parsed.month}/#{parsed.day}/#{parsed.year}"
    else
      "#{parsed.day}.#{parsed.month}.#{parsed.year}"
    end
  end

  def parse_interview_date_for_pdf(value)
    patterns = [
      [/^(\d{4})-(\d{1,2})-(\d{1,2})$/, %i[year month day]],
      [/^(\d{1,2})\.(\d{1,2})\.(\d{4})$/, %i[day month year]],
      [/^(\d{1,2})\/(\d{1,2})\/(\d{4})$/, %i[month day year]],
    ]

    patterns.each do |regex, order|
      match = value.match(regex)
      next unless match

      parts = order.each_with_index.to_h { |key, index| [key, match[index + 1].to_i] }
      date = Date.new(parts[:year], parts[:month], parts[:day])

      if date.year == parts[:year] && date.month == parts[:month] && date.day == parts[:day]
        return date
      end

      return value
    rescue ArgumentError
      return value
    end

    value
  end

  def date_locale_for_pdf(locale)
    locale.to_s == 'en' ? 'en-US' : locale.to_s
  end

  def latex_ltr_text(text)
    "\\textenglish{#{latex_escape(text)}}"
  end

  # Convert multiline text to LaTeX, escaping special characters and joining lines with LaTeX line breaks.
  def latex_multiline_text(text, convert_quotes: false)
    value = text.to_s
    value = value.gsub(/\"/, '``') if convert_quotes

    value
      .split(/\r?\n/, -1)
      .map { |line| latex_escape(line) }
      .join('~\newline~')
      .html_safe
  end

  # Sanitize multiline text for LaTeX by removing HTML tags and escaping special characters.
  def latex_sanitized_multiline_text(text)
    latex_multiline_text(
      ActionView::Base.full_sanitizer.sanitize(text).gsub("&amp;", "&"),
    )
  end

  # Script used for right-to-left transcript documents.
  RTL_SCRIPT_LOCALES = {
    'ara' => :arabic,
    'ar' => :arabic,
    'heb' => :hebrew,
    'he' => :hebrew,
  }.freeze

  # Arabic-script characters that are not matched by \p{Arabic} (punctuation,
  # digits, and combining marks such as harakat/kasra) still need to be typeset
  # with the Arabic font, otherwise XeLaTeX falls back to Open Sans and renders
  # them as missing-glyph boxes.
  ARABIC_BLOCK = /[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]/
  HEBREW_BLOCK = /[\u0590-\u05FF]/

  # Return the LaTeX script for a right-to-left content locale, or nil for LTR.
  #
  # @param locale [String, Symbol] content locale code such as 'ara' or 'heb'
  # @return [Symbol, nil] :arabic, :hebrew, or nil for left-to-right locales
  def latex_rtl_script(locale)
    code = locale.to_s.downcase.split('-').first
    RTL_SCRIPT_LOCALES[code]
  end

  # Wrap the complete text in one right-to-left script command.
  #
  # Taking the whole text (including punctuation, digits, combining marks and
  # embedded Latin words) as a single run lets the bidi algorithm order the
  # sentence correctly. Splitting on script runs would move punctuation to the
  # wrong side and reverse word order around commas.
  #
  # @param text [String] raw text to typeset
  # @param script [Symbol] RTL script, :arabic or :hebrew
  # @return [ActiveSupport::SafeBuffer] LaTeX-wrapped text
  def latex_rtl_text(text, script)
    command = { arabic: 'textarabic', hebrew: 'texthebrew' }.fetch(script.to_sym)
    "\\#{command}{#{latex_escape(text.to_s)}}".html_safe
  end

  # Wrap text in script-aware LaTeX commands so RTL/Indic glyph shaping works.
  #
  # When `rtl_script` is given (transcripts in Arabic or Hebrew), the complete
  # text is wrapped in that script's command. Otherwise the text is split into
  # script runs for mixed-language documents, keeping punctuation and combining
  # marks attached to the surrounding RTL run.
  #
  # @param text [String, nil] raw text to convert
  # @param rtl_script [Symbol, nil] RTL script of the whole document, if any
  # @return [ActiveSupport::SafeBuffer] LaTeX text with script wrappers
  def latex_multiscript(text, rtl_script: nil)
    return '' if text.nil?

    # Unescape HTML entities to avoid issues with LaTeX escaping.
    value = CGI.unescapeHTML(text.to_s)
    return latex_rtl_text(value, rtl_script) if rtl_script.present?

    latex_script_runs(value).map do |script, run|
      escaped = latex_escape(run)

      case script
      when :arabic
        "\\textarabic{#{escaped}}"
      when :hebrew
        "\\texthebrew{#{escaped}}"
      when :tamil
        "\\texttamil{#{escaped}}"
      else
        escaped
      end
    end.join.html_safe
  end

  # Split mixed-script text into runs, keeping neutral characters with an
  # adjacent RTL run when they belong to it.
  #
  # Combining marks (harakat, niqqud) and Arabic/Hebrew-specific punctuation
  # always stay inside the RTL wrapper. Spaces and common punctuation stay
  # inside the wrapper when the next non-neutral character continues the same
  # RTL script, so a sentence with commas is emitted as one RTL run.
  #
  # @param value [String] decoded text to split
  # @return [Array<Array(Symbol, String)>] pairs of run script and run text
  def latex_script_runs(value)
    chars = value.chars
    runs = []
    current_script = nil
    current = +''

    append = lambda do |script, chunk|
      if current_script == script
        current << chunk
      else
        runs << [current_script, current] if current_script
        current_script = script
        current = +chunk
      end
    end

    chars.each_with_index do |char, index|
      script = latex_char_script(char)

      if script == :neutral
        if rtl_script?(current_script) &&
          (latex_rtl_attached_neutral?(char, current_script) ||
            latex_neutral_between_rtl?(chars, index, current_script))
          current << char
        else
          append.call(:ltr, char)
        end
      else
        append.call(script == :ltr_letter ? :ltr : script, char)
      end
    end

    runs << [current_script, current] if current_script
    runs
  end

  # Classify a single character for script-run splitting.
  #
  # @param char [String] single character
  # @return [Symbol] :arabic, :hebrew, :tamil, :ltr_letter, or :neutral
  def latex_char_script(char)
    return :arabic if char.match?(/\p{Arabic}/)
    return :hebrew if char.match?(/\p{Hebrew}/)
    return :tamil if char.match?(/\p{Tamil}/)
    return :ltr_letter if char.match?(/\p{L}/)

    :neutral
  end

  # Check whether a script is right-to-left.
  #
  # @param script [Symbol, nil] script identifier
  # @return [Boolean] true for Arabic and Hebrew
  def rtl_script?(script)
    script == :arabic || script == :hebrew
  end

  # Check whether a neutral character must always stay inside the RTL run.
  #
  # @param char [String] neutral character
  # @param script [Symbol] :arabic or :hebrew
  # @return [Boolean] true for combining marks and script-specific characters
  def latex_rtl_attached_neutral?(char, script)
    return true if char.match?(/\p{M}/)

    case script
    when :arabic
      char.match?(ARABIC_BLOCK)
    when :hebrew
      char.match?(HEBREW_BLOCK)
    else
      false
    end
  end

  # Check whether the next non-neutral character continues the same RTL script.
  #
  # @param chars [Array<String>] all characters of the text
  # @param index [Integer] index of the current neutral character
  # @param script [Symbol] RTL script of the current run
  # @return [Boolean] true when the next strong character uses the same script
  def latex_neutral_between_rtl?(chars, index, script)
    j = index + 1
    while j < chars.length
      next_script = latex_char_script(chars[j])
      return next_script == script if next_script != :neutral

      j += 1
    end

    false
  end

  def latex_metadata_line(label, value)
    return if value.blank?

    "\\par{#{latex_multiscript("#{label}:")} #{latex_multiscript(value)}}".html_safe
  end

  # Footer segment for interview reference.
  # Keep archive id and date in an LTR run so numbers/order stay stable in RTL locales.
  def latex_footer_interview_reference(interview:, header_locale:)
    label = latex_multiscript(TranslationValue.for('interview', header_locale))
    ref = latex_ltr_text(
      "#{interview.archive_id}, #{interview_date_for_pdf(interview.interview_date, locale: header_locale)}",
    )

    "#{label} #{ref}".html_safe
  end

  # Generate the full footer line by joining the citation parts with commas and ending with a period.
  def latex_footer_line(interview:, project:, header_locale:, doc_type:)
    "#{latex_footer_citation_parts(
      interview: interview,
      project: project,
      header_locale: header_locale,
      doc_type: doc_type,
    ).join(', ')}.".html_safe
  end

  # Generate the citation fragments used in the PDF footer.
  def latex_footer_citation_parts(interview:, project:, header_locale:, doc_type:)
    parts = []

    if interview
      parts << latex_footer_intro(
        interview: interview,
        header_locale: header_locale,
        doc_type: doc_type,
      )

      if interview.interview_date
        parts << latex_footer_interview_reference(
          interview: interview,
          header_locale: header_locale,
        )
      end
    end

    parts << latex_multiscript(project.name(header_locale))

    if deutsche_seelen_collection?(interview)
      parts << latex_multiscript('Teilsammlung "Deutsche Seelen"')
    end

    if interview
      parts << latex_multiscript(
        "#{project.domain_with_optional_identifier}/#{header_locale}/interviews/#{interview.archive_id}",
      )
    end

    parts << latex_multiscript("(#{pdf_access_date})")

    if interview&.doi_status == 'created' && interview.used_doi_prefix.present?
      parts << latex_doi_reference(
        interview: interview,
        project: project,
        header_locale: header_locale,
      )
    end

    parts
  end

  def latex_footer_intro(interview:, header_locale:, doc_type:)
    interviewee_name = interview.anonymous_title(header_locale.to_sym)

    latex_multiscript(
      "#{TranslationValue.for("#{doc_type}_footer", header_locale)} #{interviewee_name}",
    )
  end

  def latex_doi_reference(interview:, project:, header_locale:)
    latex_multiscript(
      "DOI: https://doi.org/#{interview.used_doi_prefix}/#{project.shortname}.#{interview.archive_id}, " \
      "(#{TranslationValue.for('called', header_locale)}: #{pdf_access_date})",
    )
  end

  # TODO: Find a better way for this special case
  def deutsche_seelen_collection?(interview)
    interview&.collection&.name =~ /Deutsche Seelen/
  end

  def pdf_access_date
    Date.current.strftime('%d.%m.%Y')
  end

  # Build the speaker label emitted when the speaking person changes.
  #
  # In LTR documents the label is a prefix of the segment text. In RTL
  # documents it is rendered above the right margin of the segment by the
  # `\speakerlabeltopright` macro, so it marks the visual start of the segment
  # instead of drifting to the end of its last line.
  #
  # @param segment [Segment] segment whose speaker is rendered
  # @param speaker_id [Integer, nil] speaker id of the previously rendered speaker
  # @param rtl [Boolean] whether the document content locale is RTL
  # @param header_locale [String, Symbol] locale of the speaker name
  # @return [Array(Integer, String, String)] updated speaker id, RTL label, and LTR label
  def latex_speaker(segment, speaker_id, rtl, header_locale)
    if speaker_id != segment.speaker_id && segment.speaking_person.present?
      speaker_id = segment.speaker_id
      speaker = segment.speaking_person.name[header_locale.to_sym]
    else
      speaker = nil
    end

    if speaker.nil?
      rtl_speaker = ''
      ltr_speaker = ''
    else
      rtl_speaker = rtl ? latex_rtl_speaker(speaker) : ''
      ltr_speaker = rtl ? '' : "#{latex_escape(speaker.to_s)}: "
    end

    [speaker_id, rtl_speaker, ltr_speaker]
  end

  # Format the text of a speaker label for RTL documents.
  #
  # The caller positions the label, so only the name and its trailing colon are
  # built here. Names in a right-to-left script are wrapped in their script run
  # so that the label keeps the name in its own font and direction.
  #
  # @param speaker [String] raw speaker name
  # @return [String] LaTeX label including a trailing colon
  def latex_rtl_speaker(speaker)
    latex_multiscript(":#{speaker}")
  end
end
