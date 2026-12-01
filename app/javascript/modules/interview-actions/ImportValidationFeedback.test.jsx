import { render, screen } from '@testing-library/react';
import translate from 'modules/i18n/t';

import ImportValidationFeedback, {
    formatImportIssue,
} from './ImportValidationFeedback';

const mockTranslations = {
    'import_validation.location.sheet': { en: 'Sheet "%{value}"' },
    'import_validation.location.row': {
        en: 'Row %{value}',
        de: 'Zeile %{value}',
    },
    'import_validation.field.timecode': { en: 'Timecode' },
    'import_validation.value_message': { en: '%{field} %{value}. %{message}' },
    'import_validation.located_message': { en: '%{location}: %{message}' },
    'import_validation.empty_value': { en: '(empty)' },
    'import_validation.file.missing_header': {
        de: 'Erforderliche Spaltenüberschrift fehlt: %{column}.',
    },
    'import_validation.warnings': { de: 'Bitte prüfen Sie diese Hinweise.' },
    'import_validation.valid': {
        de: 'Die Prüfung hat keine Fehler gefunden.',
    },
    'import_validation.test': {
        en: 'Frame limit %{max}.',
        de: 'Frame-Grenze %{max}.',
    },
};
jest.mock('modules/i18n', () => ({
    useI18n: () => ({
        t: (key, params) =>
            jest
                .requireActual('modules/i18n/t')
                .default(
                    { locale: 'de', translations: mockTranslations },
                    key,
                    params
                ),
    }),
}));

test('formats translated locations values and interpolation using English fallback', () => {
    const t = (key, params) =>
        translate(
            { locale: 'de', translations: mockTranslations },
            key,
            params
        );
    const issue = {
        code: 'test',
        params: { value: '00:00:01:24', max: 23 },
        location: { sheet: 'default', row: 5 },
    };
    const original = JSON.stringify(issue);
    expect(formatImportIssue(issue, t)).toBe(
        'Sheet "default", Zeile 5: Timecode "00:00:01:24". Frame-Grenze 23.'
    );
    expect(JSON.stringify(issue)).toBe(original);
    expect(
        formatImportIssue({ ...issue, params: { value: null, max: 23 } }, t)
    ).toContain('Timecode (empty).');
});

test('renders uploaded content as escaped text', () => {
    render(
        <ImportValidationFeedback
            status="invalid"
            issues={[
                {
                    code: 'test',
                    params: { value: '<script>bad</script>', max: 23 },
                    location: { row: 2 },
                },
            ]}
        />
    );
    expect(screen.getByRole('listitem')).toHaveTextContent(
        'Zeile 2: Timecode "<script>bad</script>". Frame-Grenze 23.'
    );
    expect(document.querySelector('script')).toBeNull();
});

/** Checks that missing columns use the shared translated issue renderer. */
test('renders missing header feedback without a timecode field prefix', () => {
    render(
        <ImportValidationFeedback
            status="invalid"
            issues={[
                {
                    code: 'file.missing_header',
                    params: { column: 'Speaker / Sprecher' },
                    location: {},
                },
            ]}
        />
    );
    expect(screen.getByRole('listitem')).toHaveTextContent(
        'Erforderliche Spaltenüberschrift fehlt: Speaker / Sprecher.'
    );
});

test('announces a successful check even when there are no issues', () => {
    render(<ImportValidationFeedback status="valid" issues={[]} />);
    expect(screen.getByRole('status')).toHaveClass(
        'InlineNotification--success'
    );
    expect(screen.getByRole('status')).toHaveTextContent(
        'Die Prüfung hat keine Fehler gefunden.'
    );
    expect(screen.queryByRole('list')).not.toBeInTheDocument();
});

test('shows non-blocking warnings instead of green success feedback', () => {
    render(
        <ImportValidationFeedback
            status="valid"
            issues={[]}
            warnings={[{ code: 'test', params: { max: 23 }, location: {} }]}
        />
    );
    expect(screen.getByRole('alert')).toHaveClass(
        'InlineNotification--warning'
    );
    expect(screen.getByRole('listitem')).toHaveTextContent('Frame-Grenze 23.');
    expect(
        screen.queryByText('Die Prüfung hat keine Fehler gefunden.')
    ).not.toBeInTheDocument();
});
