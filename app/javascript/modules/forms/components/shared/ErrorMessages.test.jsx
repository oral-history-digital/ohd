import { render, screen } from '@testing-library/react';

import ErrorMessages from './ErrorMessages';

jest.mock('modules/i18n', () => ({
    useI18n: () => ({ t: (key) => key }),
}));

test('omits hidden field errors and hides the summary when no visible errors remain', () => {
    const props = {
        scope: 'transcript',
        elements: [
            { attribute: 'tape_durations', hidden: true },
            { attribute: 'data', elementType: 'input', type: 'file' },
        ],
        errors: { tape_durations: true, data: true },
    };
    const { rerender, container } = render(<ErrorMessages {...props} />);
    expect(screen.getAllByRole('listitem')).toHaveLength(1);
    expect(screen.getByRole('listitem')).toHaveTextContent(
        'activerecord.attributes.transcript.data'
    );
    expect(screen.queryByText(/tape_durations/)).not.toBeInTheDocument();
    rerender(<ErrorMessages {...props} errors={{ tape_durations: true }} />);
    expect(container).toBeEmptyDOMElement();
});

test.each([{}, { elementType: 'input' }])(
    'uses the text-input error message when defaults are omitted: %j',
    (definition) => {
        render(
            <ErrorMessages
                scope="transcript"
                elements={[{ attribute: 'tape_durations', ...definition }]}
                errors={{ tape_durations: true }}
            />
        );
        expect(screen.getByRole('listitem')).toHaveTextContent(
            'activerecord.errors.default.text_input'
        );
        expect(screen.getByRole('listitem')).not.toHaveTextContent('undefined');
    }
);

test('preserves custom labels and individual errors for visible fields', () => {
    render(
        <ErrorMessages
            scope="transcript"
            elements={[
                {
                    attribute: 'timecode',
                    label: 'Timecode',
                    individualErrorMsg: 'invalid_timecode',
                },
            ]}
            errors={{ timecode: true }}
        />
    );
    expect(screen.getByRole('listitem')).toHaveTextContent(
        'Timecode: activerecord.errors.models.transcript.attributes.timecode.invalid_timecode'
    );
});
