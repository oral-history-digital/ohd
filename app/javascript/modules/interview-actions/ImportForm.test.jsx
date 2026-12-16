import {
    act,
    fireEvent,
    render,
    screen,
    waitFor,
} from '@testing-library/react';

import ImportForm from './ImportForm';

jest.mock('modules/routes', () => ({ usePathBase: () => '/adg/de' }));
jest.mock('modules/i18n', () => ({
    useI18n: () => ({ t: (key) => key }),
}));
jest.mock('modules/person', () => ({
    usePeople: () => ({
        data: { 1: { display_name: 'Alice Miller', initials: 'AM' } },
    }),
}));

test('discovers file speakers and submits suggested mappings to both validation and import', async () => {
    window.fetch = jest.fn().mockImplementation((url) =>
        Promise.resolve({
            status: 200,
            json: async () =>
                url.endsWith('/speakers')
                    ? { speakers: ['IP_AM', 'INT'] }
                    : { valid: true, issues: [] },
        })
    );
    const submitData = jest.fn();
    render(
        <ImportForm
            scope="edit_table"
            resource="edit_tables"
            onCancel={jest.fn()}
            submitData={submitData}
            submitText="import"
            values={{
                archive_id: 'adg001',
                contributions_attributes: [
                    { id: 10, person_id: 1, speaker_designation: '' },
                ],
            }}
            elements={[
                {
                    attribute: 'data',
                    type: 'file',
                    elementType: 'input',
                    validate: (value) => value instanceof File,
                },
                {
                    attribute: 'contributions_attributes',
                    elementType: 'speakerDesignationInputs',
                },
            ]}
        />
    );
    fireEvent.change(
        screen.getByLabelText(/activerecord.attributes.edit_table.data/, {
            selector: 'input',
        }),
        {
            target: { files: [new File(['csv'], 'table.csv')] },
        }
    );
    await waitFor(() =>
        expect(
            screen.getByRole('combobox', { name: 'Alice Miller' })
        ).toHaveValue('IP_AM')
    );
    expect(fetch.mock.calls[0][0]).toBe('/adg/de/edit_tables/speakers');
    fireEvent.change(screen.getByRole('combobox', { name: 'Alice Miller' }), {
        target: { value: 'INT' },
    });
    fireEvent.click(
        screen.getByRole('button', { name: 'import_validation.check_file' })
    );
    await screen.findByText('import_validation.valid');
    expect(submitData).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'import' }));
    await waitFor(() => expect(submitData).toHaveBeenCalledTimes(1));
    expect(fetch.mock.calls[1][0]).toBe('/adg/de/edit_tables/validate');
    expect(
        fetch.mock.calls[1][1].body.get(
            'edit_table[contributions_attributes][0][speaker_designation]'
        )
    ).toBe('INT');
    expect(
        submitData.mock.calls[0][1].edit_table.contributions_attributes
    ).toEqual([{ id: 10, person_id: 1, speaker_designation: 'INT' }]);
    await act(async () => submitData.mock.calls[0][3]());
    expect(screen.getByText('import_validation.queued')).toBeInTheDocument();
});

test.each([
    ['transcript', 'transcripts'],
    ['edit_table', 'edit_tables'],
])(
    '%s requires a new check after changing settings or replacing the file',
    async (scope, resource) => {
        window.fetch = jest.fn().mockImplementation((url) =>
            Promise.resolve({
                status: 200,
                json: async () =>
                    url.endsWith('/speakers')
                        ? { speakers: [] }
                        : { valid: true, issues: [] },
            })
        );
        const submitData = jest.fn();
        render(
            <ImportForm
                scope={scope}
                resource={resource}
                onCancel={jest.fn()}
                submitData={submitData}
                submitText="import"
                values={{ archive_id: 'adg001' }}
                elements={[
                    {
                        attribute: 'data',
                        type: 'file',
                        elementType: 'input',
                        validate: (value) => value instanceof File,
                    },
                    { attribute: 'option', elementType: 'switch' },
                ]}
            />
        );
        const fileInput = screen.getByLabelText(
            `activerecord.attributes.${scope}.data`,
            { selector: 'input', exact: false }
        );
        fireEvent.change(fileInput, {
            target: { files: [new File(['first'], 'first.csv')] },
        });
        for (const change of ['settings', 'file']) {
            const check = screen.getByRole('button', {
                name: 'import_validation.check_file',
            });
            await waitFor(() => expect(check).toBeEnabled());
            fireEvent.click(check);
            await screen.findByText('import_validation.valid');
            expect(
                screen.getByRole('button', { name: 'import' })
            ).toBeEnabled();
            if (change === 'settings') {
                fireEvent.click(screen.getByRole('switch'));
            } else {
                fireEvent.change(fileInput, {
                    target: { files: [new File(['second'], 'second.csv')] },
                });
            }
            expect(
                screen.queryByText('import_validation.valid')
            ).not.toBeInTheDocument();
            expect(
                screen.queryByRole('button', { name: 'import' })
            ).not.toBeInTheDocument();
            expect(
                screen.getByRole('button', {
                    name: 'import_validation.check_file',
                })
            ).toBeInTheDocument();
            expect(submitData).not.toHaveBeenCalled();
            await waitFor(() =>
                expect(
                    screen.getByRole('button', {
                        name: 'import_validation.check_file',
                    })
                ).toBeEnabled()
            );
        }
    }
);

test.each([
    ['transcript', 'transcripts', 'file.edit_table_in_transcript'],
    ['edit_table', 'edit_tables', 'file.transcript_in_edit_table'],
])(
    '%s shows wrong-file guidance immediately and clears it when the file is replaced',
    async (scope, resource, code) => {
        window.fetch = jest.fn().mockResolvedValue({
            status: 422,
            json: async () => ({
                valid: false,
                issues: [{ code, params: {}, location: {} }],
            }),
        });
        render(
            <ImportForm
                scope={scope}
                resource={resource}
                onCancel={jest.fn()}
                submitData={jest.fn()}
                submitText="import"
                values={{ archive_id: 'adg001' }}
                elements={[
                    {
                        attribute: 'data',
                        type: 'file',
                        elementType: 'input',
                        validate: (value) => value instanceof File,
                    },
                ]}
            />
        );
        fireEvent.change(
            screen.getByLabelText(`activerecord.attributes.${scope}.data`, {
                selector: 'input',
                exact: false,
            }),
            {
                target: { files: [new File(['wrong'], 'wrong.csv')] },
            }
        );
        const check = screen.getByRole('button', {
            name: 'import_validation.check_file',
        });
        await screen.findByText(`import_validation.${code}`);
        expect(check).toBeDisabled();
        expect(fetch).toHaveBeenCalledTimes(1);
        expect(fetch.mock.calls[0][0]).toMatch(/\/speakers$/);
        expect(
            screen.queryByText('import_validation.speakers_unavailable')
        ).not.toBeInTheDocument();
        expect(
            screen.queryByRole('button', { name: 'import' })
        ).not.toBeInTheDocument();
        fetch.mockResolvedValueOnce({
            status: 200,
            json: async () => ({ speakers: [] }),
        });
        fireEvent.change(
            screen.getByLabelText(`activerecord.attributes.${scope}.data`, {
                selector: 'input',
                exact: false,
            }),
            { target: { files: [new File(['correct'], 'correct.csv')] } }
        );
        await waitFor(() => expect(check).toBeEnabled());
        expect(
            screen.queryByText(`import_validation.${code}`)
        ).not.toBeInTheDocument();
    }
);
