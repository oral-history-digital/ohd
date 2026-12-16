import { fireEvent, render, screen } from '@testing-library/react';

import ContributionForm from './ContributionForm';

jest.mock('modules/i18n', () => ({
    useI18n: () => ({ t: (key) => key, locale: 'en' }),
}));
jest.mock('modules/routes', () => ({ usePathBase: () => '/test/en' }));
jest.mock('modules/help-text', () => ({ HelpText: () => null }));
jest.mock('modules/person', () => ({
    usePeople: () => ({
        data: { 1: { id: 1, name: { en: 'Fulano Tal' }, initials: 'FT' } },
    }),
    useInvalidateInterviewContributors: () => jest.fn(),
    useInvalidateAllPersonData: () => jest.fn(),
    PersonForm: () => null,
}));

const types = { 2: { id: 2, name: { en: 'Interviewer' } } };

test('new contributor forms show the designation and submit the selected person initials', () => {
    const save = jest.fn();
    render(
        <ContributionForm
            locale="en"
            contributionTypes={types}
            interview={{ id: 7 }}
            submitData={save}
        />
    );
    expect(
        screen.getByLabelText(
            'activerecord.attributes.contribution.speaker_designation'
        )
    ).toHaveValue('');
    fireEvent.change(
        screen.getByLabelText(/activerecord.attributes.contribution.person_id/),
        { target: { value: '1' } }
    );
    fireEvent.change(
        screen.getByLabelText(
            /activerecord.attributes.contribution.contribution_type_id/
        ),
        { target: { value: '2' } }
    );
    expect(
        screen.getByLabelText(
            'activerecord.attributes.contribution.speaker_designation'
        )
    ).toHaveValue('FT');
    fireEvent.click(screen.getByRole('button', { name: 'submit' }));
    expect(save.mock.calls[0][1].contribution).toMatchObject({
        person_id: '1',
        speaker_designation: 'FT',
        interview_id: 7,
    });
});

test('editing a contributor preserves the saved designation', () => {
    render(
        <ContributionForm
            locale="en"
            contributionTypes={types}
            submitData={jest.fn()}
            data={{
                id: 8,
                person_id: 1,
                contribution_type_id: 2,
                speaker_designation: 'INT',
                workflow_state: 'public',
            }}
        />
    );
    expect(
        screen.getByLabelText(
            'activerecord.attributes.contribution.speaker_designation'
        )
    ).toHaveValue('INT');
});
