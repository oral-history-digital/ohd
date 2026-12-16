# Import validation

This reference describes the checks for transcript and edit-table uploads,
including blocking errors, warnings, and failure handling.

## Check and upload

Select **Check uploaded file** to run backend validation without changing interview
data. The form shows errors and warnings. Errors block upload; warnings allow you
to review the result and continue. Changing the file or import settings requires
another check.

After upload, a background job validates the import again and sends a completion
or failure email. A successful pre-check does not guarantee that the job succeeds:
the interview data may change between checking and importing.

## File and timestamp rules

- Transcript spreadsheets support CSV, ODS, XLSX, XLSM, XLS, and XLM. Each worksheet
  needs timecode, speaker, and transcript columns; use the import template for
  accepted headings. Additional columns are allowed.
- Edit-table CSV files accept template headings in any language stored in the
  translation database, independently of the UI language. Content-language
  suffixes such as `(ger)` and `(eng)` must match. Duplicate columns for the same
  field, such as both `Band` and `Tape`, are rejected. Error messages use the UI
  language.
- CSV files support tabs, semicolons, and commas. The reader detects the delimiter
  from the required headers and rejects ambiguous or inconsistent separators.
- Spreadsheet and edit-table timecodes use `HH:MM:SS.mmm`, for example
  `00:04:29.000`. Surrounding whitespace is trimmed. Minutes and seconds must be
  between `00` and `59`; milliseconds need exactly three digits.
- Transcript spreadsheets can instead use `HH:MM:SS:FF` when frame mode is selected.
  Supported frame rates are 24, 25, 30, 50, and 60 fps. Frame numbers start at zero
  and must be below the selected rate. The importer converts them to milliseconds;
  it does not guess whether a value contains frames.
- Timestamps must be unique per tape, regardless of speaker. Spreadsheet rows must
  be in chronological order, including across worksheets. Edit-table rows must be
  in chronological order within each tape.

## Format-specific checks

- **Transcript updates:** without **Delete existing transcript**, a timestamp must
  match at most one existing segment on the selected tape. Existing duplicates
  block the update. Replacement ignores existing duplicates but still rejects
  duplicates in the uploaded file.
- **VTT and SRT:** the reader checks file structure, source timestamp syntax, and
  cue intervals. Each cue must end after it starts. VTT uses a dot before
  milliseconds; SRT uses a comma. VTT also requires a `WEBVTT` header.
- **ODT:** tape durations and optional time shifts use `HH:MM:SS`. Comma-separated
  entries apply to consecutive tapes starting with the selected tape. Each tape
  must exist, each duration must exceed its shift, and a supplied shift list must
  have the same number of entries as the duration list. ODT segment timestamps
  are generated from the text rather than supplied in the file.
- **Edit tables:** tape numbers must be positive integers. References-only imports
  must match exactly one existing segment by tape and timestamp. In both modes,
  every register-link ID must identify an entry in the interview's project.
  Separate multiple IDs with `#`; surrounding whitespace is trimmed. Missing,
  malformed, and other-project IDs block the import by default. With **Skip
  invalid register links** enabled, they produce row-level warnings instead.
  Both import modes omit these links and retain valid links.

A full edit-table pre-check warns about translation columns for languages not
assigned as first or second translation languages of the interview. Those columns
are ignored; assigning a second spoken language is not sufficient. To import the
texts, assign the translation language and check the file again before importing.
References-only imports skip this warning because they do not import text.

Transcript uploads also check that the destination language is assigned to the
interview and permitted for transcript import. Tapes and speaker mappings are
resolved within the authorized interview. Speaker mappings apply only to that upload:
file labels resolve to people for segment speaker assignments and do not change
contributors' saved speaker designations. This applies to spreadsheet, subtitle,
ODT, and edit-table imports, including speaker-only updates. Calculated initials
are used as the default speaker designation when no manual designation is saved,
including for export labels and suggested import mappings. Leaving an import
mapping explicitly blank ("Choose…") excludes that person from matching for the
upload; it does not fall back to their initials or another contribution role.
When no mapping is supplied for a person, their existing designation or calculated
initials remain available for default matching. Labels matching several different
people remain unassigned on import; choose distinct file labels to resolve the
mapping, or set distinct manual designations when using default matching.
Transcript CSV and edit-table exports fall back to the segment's legacy speaker
label when no person-based designation is available. Exporting a legacy label
does not assign that segment to a person.

## Wrong import type

The file check recognizes edit-table headings in a transcript upload and transcript
headings in an edit-table upload. It directs you to the matching importer before
checking timestamps or reporting missing edit-table columns. Edit-table detection
uses translated tape, timecode, speaker, and transcript headings together; extra
columns in an otherwise valid transcript do not by themselves identify an edit table.
The form shows a recognizable wrong-file error as soon as the file is selected,
without requiring a click on the check button. Select the correct file to clear
this error and enable checking again. These checks also protect queued imports.

## Duration errors and plausibility warnings

Transcript spreadsheet and subtitle imports reject saved segment durations above
`99,999.999` seconds. If the tape has a positive stored duration, segment starts
and saved ends must not exceed the tape end by more than **one second**.
These boundary checks are skipped when the tape duration is unknown.

The pre-check reports these non-blocking warnings:

- A spreadsheet interval between consecutive starts exceeds **10 minutes**.
- A final spreadsheet segment would exceed **10 minutes**, based on the stored
  tape end. Check for missing rows or incorrect tape-duration metadata.
- A subtitle cue lasts longer than **10 minutes**.
- The latest subtitle end leaves a gap of at least **10 minutes and 20% of the
  tape duration** before the stored tape end.

Edit-table pre-checks apply the spreadsheet warnings separately for each tape.
They also warn when a row contains original transcript text but no translation
for an assigned translation language. Each language gets one warning with the
total number of missing translations and up to 10 affected row numbers across
all tapes. Blank original-text rows are excluded. Partial translations do not
block import.
Edit tables also show one non-blocking warning at the first row where the tape
number decreases, including in references-only mode. Each row still uses its
specified tape. Timestamp ordering within each tape remains mandatory.
References-only imports skip timing and translation-completeness warnings; ODT
imports skip all plausibility warnings. If warnings
occur during replacement, the form also highlights the replacement scope.

## Errors and data safety

The forms explain update modes as plain text and destructive replacement as a
warning notification. Selecting transcript deletion highlights its consequences.
These explanations do not depend on plausibility warnings.

Validation issues contain a code, message parameters, and a source location.
The UI and emails translate these into readable messages. Locations identify the
row or subtitle line, with tape and worksheet details where applicable. CSV
messages omit worksheet names.

When links are skipped, the completion email states that the import completed
with omissions and includes the total count and omitted IDs by row and tape.
It reports the links actually skipped by the job, which can differ from the
pre-check if register entries change before import.

Imports validate before deletion and apply writes in a transaction. A failed
import rolls back its changes. The selected mode determines what is retained:

- **Transcript update:** updates matching segments and creates missing ones on the
  selected tape. Segments absent from the file and texts in other languages remain.
- **Delete existing transcript:** deletes all segments on the selected tape,
  including their timecodes, speaker assignments, texts in **all languages**,
  headings, keywords, and annotations. Only uploaded content is recreated.
  Other tapes remain unchanged.
- **Full edit-table import:** replaces **all tapes and segments of the interview**,
  including texts in all languages, headings, keywords, and annotations. Only file
  content is recreated; content missing from the file is lost.
- **References and headings only:** retains tapes, segments, timecodes, speaker
  assignments, texts in all languages, and annotations. Applies supplied headings
  and register links to matching segments.
