import {
    act,
    fireEvent,
    render,
    screen,
    waitFor,
    within,
} from '@testing-library/react';
import { submitData as submitDataAction } from 'modules/data';
import { Provider } from 'react-redux';
import { createStore } from 'redux';

import UploadTranscript from './UploadTranscript';

jest.mock('modules/data', () => ({
    getCurrentInterview: (state) =>
        state.data.interviews[state.archive.archiveId],
    getLanguages: (state) => state.data.languages,
    getMarkTextStatus: (state) => state.data.statuses.mark_text,
    submitData: jest.fn(),
}));
jest.mock('modules/routes', () => ({ usePathBase: () => '/adg/de' }));
jest.mock('modules/i18n', () => ({
    useI18n: () => ({ locale: 'de', t: (key) => key }),
}));
jest.mock('modules/person', () => ({ usePeople: () => ({ data: {} }) }));
jest.mock('./hooks/useImportFileInspection', () => ({
    useImportFileInspection: () => ({
        speakers: null,
        isLoading: false,
        error: false,
        issues: [],
    }),
}));

beforeEach(() => {
    window.fetch = jest.fn().mockResolvedValue({
        status: 200,
        json: async () => ({ valid: true, issues: [] }),
    });
});

/**
 * Opens the real modal and supplies required form fields.
 * @param {Function} submitData - Redux mutation callback.
 * @param {number[]|null} [tapeNumbers=[1]] - Existing tapes, or null while loading.
 * @returns {HTMLElement} Import dialog.
 */
function openForm(submitData, tapeNumbers = [1]) {
    submitDataAction.mockImplementation((...args) => {
        submitData(...args);
        return { type: 'QUEUE_TRANSCRIPT' };
    });
    const state = {
        archive: { archiveId: 'adg001' },
        data: {
            interviews: {
                adg001: {
                    contributions: {},
                    primary_language_id: 1,
                    tape_numbers: tapeNumbers,
                },
            },
            languages: { 1: { id: 1, name: 'German' } },
        },
    };
    const store = createStore(() => state);
    render(
        <Provider store={store}>
            <UploadTranscript />
        </Provider>
    );
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(
        screen.getAllByRole('link', {
            name: 'transcript_template',
            hidden: true,
        })
    ).toHaveLength(1);
    fireEvent.click(
        screen.getByRole('button', { name: 'edit.upload_transcript.title' })
    );
    const dialog = screen.getByRole('dialog');
    expect(
        screen.getAllByRole('link', {
            name: 'transcript_template',
            hidden: true,
        })
    ).toHaveLength(2);
    if (!Array.isArray(tapeNumbers) || tapeNumbers.length === 0) return dialog;
    fireEvent.change(
        within(dialog).getByLabelText(
            /activerecord.attributes.transcript.data/,
            { selector: 'input' }
        ),
        {
            target: { files: [new File(['text'], 'transcript.csv')] },
        }
    );
    return dialog;
}

test('preselects the only eligible language without an empty option', () => {
    const dialog = openForm(jest.fn());
    const language = within(dialog).getByLabelText(
        /activerecord.attributes.transcript.transcript_language_id/,
        { selector: 'select' }
    );
    expect(language).toHaveValue('1');
    expect(within(language).getAllByRole('option')).toHaveLength(1);
});

test('checks first and only queues after an explicit second submission', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData);
    const submit = within(dialog).getByRole('button', {
        name: 'import_validation.check_file',
    });
    expect(fetch).not.toHaveBeenCalled();
    expect(submit).toBeEnabled();
    fireEvent.click(submit);
    expect(submit).toBeDisabled();
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(submitData).toHaveBeenCalledWith(
        { pathBase: '/adg/de' },
        {
            transcript: expect.objectContaining({
                archive_id: 'adg001',
                tape_number: '1',
                transcript_language_id: '1',
            }),
        },
        expect.any(Object),
        expect.any(Function)
    );
    expect(
        screen.queryByText('import_validation.queued')
    ).not.toBeInTheDocument();
    await act(async () => submitData.mock.calls[0][3]());
    expect(screen.getByRole('status')).toHaveClass(
        'InlineNotification--success'
    );
    expect(
        screen.getByText('import_validation.queued_hint')
    ).toBeInTheDocument();
    expect(
        within(dialog).queryByRole('link', { name: 'transcript_template' })
    ).not.toBeInTheDocument();
    fireEvent.click(within(dialog).getByRole('button', { name: 'close' }));
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(
        screen.getByRole('button', { name: 'edit.upload_transcript.title' })
    ).toHaveClass('GenericButton--contained');
});

test('submit displays issues in InlineNotification and editing clears them without a request', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData);
    fetch.mockResolvedValueOnce({
        status: 422,
        json: async () => ({
            valid: false,
            issues: [
                {
                    code: 'timecode.minutes_out_of_range',
                    params: {},
                    location: {},
                },
            ],
        }),
    });
    const submit = within(dialog).getByRole('button', {
        name: 'import_validation.check_file',
    });
    fireEvent.click(submit);
    expect(
        await screen.findByText(
            'import_validation.timecode.minutes_out_of_range'
        )
    ).toBeInTheDocument();
    expect(screen.getByRole('alert')).toHaveClass('InlineNotification--error');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('switch', {
            name: 'activerecord.attributes.transcript.delete_existing',
        })
    );
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
    expect(fetch).toHaveBeenCalledTimes(1);
    fireEvent.click(submit);
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(fetch).toHaveBeenCalledTimes(2);
});

test('keeps the form on queue request failure and resets after closing', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData);
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'import_validation.check_file',
        })
    );
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    await act(async () => submitData.mock.calls[0][2].onError({}));
    expect(
        screen.getByText('import_validation.import_failed')
    ).toBeInTheDocument();
    expect(screen.getByRole('alert')).toHaveClass('InlineNotification--error');
    expect(within(dialog).getByTestId('transcript-form')).toBeInTheDocument();
    fireEvent.click(within(dialog).getByRole('button', { name: 'cancel' }));
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    fireEvent.click(
        screen.getByRole('button', { name: 'edit.upload_transcript.title' })
    );
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
    expect(
        within(screen.getByRole('dialog')).getByLabelText(
            /activerecord.attributes.transcript.data/,
            { selector: 'input' }
        ).files
    ).toHaveLength(0);
});

test('shows checking and prevents duplicate submissions while validation is pending', async () => {
    let finish;
    fetch.mockImplementationOnce(
        () =>
            new Promise((resolve) => {
                finish = resolve;
            })
    );
    const submitData = jest.fn();
    const dialog = openForm(submitData);
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'import_validation.check_file',
        })
    );
    expect(screen.getByText('import_validation.checking')).toBeInTheDocument();
    fireEvent.submit(within(dialog).getByTestId('transcript-form'));
    expect(fetch).toHaveBeenCalledTimes(1);
    expect(submitData).not.toHaveBeenCalled();
    await act(async () =>
        finish({ status: 200, json: async () => ({ valid: true, issues: [] }) })
    );
    expect(submitData).not.toHaveBeenCalled();
    expect(screen.getByText('import_validation.valid')).toBeInTheDocument();
});

test('preselects the only existing tape by its number', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData, [8]);
    const tape = within(dialog).getByLabelText(
        /activerecord.attributes.transcript.tape_number/,
        { selector: 'select' }
    );
    expect(tape).toHaveValue('8');
    expect(within(tape).getAllByRole('option')).toHaveLength(1);
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'import_validation.check_file',
        })
    );
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(submitData.mock.calls[0][1].transcript.tape_number).toBe('8');
});

test('requires an explicit existing tape when numbering has gaps', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData, [2, 7]);
    const tape = within(dialog).getByLabelText(
        /activerecord.attributes.transcript.tape_number/,
        { selector: 'select' }
    );
    expect(tape).toHaveValue('');
    expect(
        within(tape)
            .getAllByRole('option')
            .map((option) => option.value)
    ).toEqual(['', '2', '7']);
    const submit = within(dialog).getByRole('button', {
        name: 'import_validation.check_file',
    });
    fireEvent.click(submit);
    expect(fetch).not.toHaveBeenCalled();
    fireEvent.change(tape, { target: { value: '7' } });
    fireEvent.click(submit);
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(submitData.mock.calls[0][1].transcript.tape_number).toBe('7');
});

test('explains the selected starting tape for ODT using translation keys', () => {
    const dialog = openForm(jest.fn(), [1, 4]);
    fireEvent.change(
        within(dialog).getByLabelText(
            /activerecord.attributes.transcript.data/,
            { selector: 'input' }
        ),
        {
            target: { files: [new File(['text'], 'transcript.odt')] },
        }
    );
    expect(
        within(dialog).getByLabelText(/transcript_import.starting_tape/, {
            selector: 'select',
        })
    ).toBeInTheDocument();
    expect(
        within(dialog).getByText('transcript_import.starting_tape_help')
    ).toBeInTheDocument();
});

test.each([
    [[], 'alert', 'transcript_import.no_tapes'],
    [null, 'status', 'transcript_import.loading_tapes'],
])('blocks importing when tapes are %j', (numbers, role, message) => {
    const dialog = openForm(jest.fn(), numbers);
    expect(within(dialog).getByRole(role)).toHaveTextContent(message);
    expect(
        within(dialog).queryByRole('button', {
            name: 'import_validation.check_file',
        })
    ).not.toBeInTheDocument();
    expect(fetch).not.toHaveBeenCalled();
});

test('allows explicit upload after warnings and clears warnings when settings change', async () => {
    const submitData = jest.fn();
    const dialog = openForm(submitData);
    fetch.mockResolvedValue({
        status: 200,
        json: async () => ({
            valid: true,
            issues: [],
            warnings: [
                {
                    code: 'plausibility.long_subtitle',
                    params: {},
                    location: {},
                },
            ],
        }),
    });
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'import_validation.check_file',
        })
    );
    expect(await screen.findByRole('alert')).toHaveClass(
        'InlineNotification--warning'
    );
    expect(submitData).not.toHaveBeenCalled();
    expect(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    ).toBeEnabled();
    fireEvent.click(
        within(dialog).getByRole('switch', {
            name: 'activerecord.attributes.transcript.delete_existing',
        })
    );
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'import_validation.check_file',
        })
    );
    await screen.findByRole('alert');
    fireEvent.click(
        within(dialog).getByRole('button', {
            name: 'edit.upload_transcript.title',
        })
    );
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(fetch).toHaveBeenCalledTimes(2);
    await act(async () => submitData.mock.calls[0][3]());
    expect(screen.getByText('import_validation.queued')).toBeInTheDocument();
});

test('CSV validation summaries omit the hidden ODT tape-duration field', () => {
    const dialog = openForm(jest.fn(), [1, 2]);
    fireEvent.submit(within(dialog).getByTestId('transcript-form'));
    const summary = within(dialog).getByRole('list');
    expect(summary).toHaveTextContent(
        'activerecord.attributes.transcript.tape_number'
    );
    expect(summary).not.toHaveTextContent('tape_durations');
    expect(summary).not.toHaveTextContent('undefined');
});

test('highlights replacement scope when deletion is selected and restores update scope when cleared', () => {
    const dialog = openForm(jest.fn());
    const updateKey = 'import_validation.scope.transcript_update';
    const replaceKey = 'import_validation.scope.transcript_replace';
    expect(within(dialog).getByText(updateKey)).toHaveClass('explanation');
    expect(
        within(dialog).getByText(updateKey).closest('.InlineNotification')
    ).toBeNull();
    expect(within(dialog).queryByText(replaceKey)).not.toBeInTheDocument();
    const toggle = within(dialog).getByRole('switch', {
        name: 'activerecord.attributes.transcript.delete_existing',
    });
    fireEvent.click(toggle);
    expect(
        within(dialog).getByText(replaceKey).closest('[role="status"]')
    ).toHaveClass('InlineNotification--warning');
    expect(within(dialog).queryByText(updateKey)).not.toBeInTheDocument();
    expect(fetch).not.toHaveBeenCalled();
    fireEvent.click(toggle);
    expect(within(dialog).getByText(updateKey)).toBeInTheDocument();
    expect(within(dialog).queryByText(replaceKey)).not.toBeInTheDocument();
});
