import { useState } from 'react';

import { fireEvent, render, screen } from '@testing-library/react';
import PropTypes from 'prop-types';

import SpeakerDesignationField from './SpeakerDesignationField';

jest.mock('modules/i18n', () => ({
    useI18n: () => ({ t: (key) => key }),
}));

/**
 * Supplies live form values to exercise selection and manual designation changes.
 * @param {Object} props - Initial designation and submission observer.
 * @returns {React.ReactElement} Minimal contributor form.
 */
function TestForm({ initialValue, onSubmit }) {
    const [values, setValues] = useState({ speaker_designation: initialValue });
    return (
        <form
            onSubmit={(event) => {
                event.preventDefault();
                onSubmit(values);
            }}
        >
            <select
                aria-label="Person"
                value={values.person_id || ''}
                onChange={(event) =>
                    setValues((previous) => ({
                        ...previous,
                        person_id: event.target.value,
                    }))
                }
            >
                <option value="">Choose</option>
                <option value="1">Fulano Tal</option>
                <option value="2">Anna Miller</option>
                <option value="3">Unnamed</option>
            </select>
            <SpeakerDesignationField
                scope="contribution"
                attribute="speaker_designation"
                value={values.speaker_designation}
                formValues={values}
                people={{
                    1: { initials: 'FT' },
                    2: { initials: 'AM' },
                    3: { initials: '' },
                }}
                handleChange={(name, value) =>
                    setValues((previous) => ({ ...previous, [name]: value }))
                }
                touchField={() => {}}
            />
            <button type="submit">Save</button>
        </form>
    );
}

TestForm.propTypes = {
    initialValue: PropTypes.string,
    onSubmit: PropTypes.func.isRequired,
};

test('prefills initials on selection and follows person changes until manually edited', () => {
    const save = jest.fn();
    render(<TestForm onSubmit={save} />);
    const person = screen.getByRole('combobox', { name: 'Person' });
    const designation = screen.getByRole('textbox');
    fireEvent.change(person, { target: { value: '1' } });
    expect(designation).toHaveValue('FT');
    fireEvent.change(person, { target: { value: '2' } });
    expect(designation).toHaveValue('AM');
    fireEvent.change(designation, { target: { value: 'CUSTOM' } });
    fireEvent.change(person, { target: { value: '1' } });
    expect(designation).toHaveValue('CUSTOM');
    fireEvent.click(screen.getByRole('button', { name: 'Save' }));
    expect(save).toHaveBeenCalledWith({
        person_id: '1',
        speaker_designation: 'CUSTOM',
    });
});

test('submits automatic initials and allows an explicit empty edit', () => {
    const save = jest.fn();
    render(<TestForm onSubmit={save} />);
    fireEvent.change(screen.getByRole('combobox'), { target: { value: '1' } });
    fireEvent.click(screen.getByRole('button', { name: 'Save' }));
    expect(save).toHaveBeenLastCalledWith({
        person_id: '1',
        speaker_designation: 'FT',
    });
    fireEvent.change(screen.getByRole('textbox'), { target: { value: '' } });
    fireEvent.change(screen.getByRole('combobox'), { target: { value: '2' } });
    expect(screen.getByRole('textbox')).toHaveValue('');
});

test('preserves existing manual designations and handles people without initials', () => {
    const { unmount } = render(
        <TestForm initialValue="INT" onSubmit={jest.fn()} />
    );
    fireEvent.change(screen.getByRole('combobox'), { target: { value: '1' } });
    expect(screen.getByRole('textbox')).toHaveValue('INT');
    unmount();
    render(<TestForm onSubmit={jest.fn()} />);
    fireEvent.change(screen.getByRole('combobox'), { target: { value: '3' } });
    expect(screen.getByRole('textbox')).toHaveValue('');
});
