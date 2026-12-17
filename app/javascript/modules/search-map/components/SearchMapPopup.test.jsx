/* eslint-disable react/prop-types */
import { fireEvent, render, screen } from '@testing-library/react';
import { setArchiveId } from 'modules/archive';
import { useProjectDetail } from 'modules/data';
import { sendTimeChangeRequest } from 'modules/media-player';
import { useDispatch } from 'react-redux';

import useMapReferences from '../map-references/useMapReferences';
import SearchMapPopup from './SearchMapPopup';

jest.mock('modules/archive', () => ({
    setArchiveId: jest.fn((id) => ({ type: 'setArchiveId', id })),
}));
jest.mock('modules/data', () => ({ useProjectDetail: jest.fn() }));
jest.mock('modules/i18n', () => ({ useI18n: () => ({ t: (key) => key }) }));
jest.mock('modules/interview-helpers', () => ({
    TapeAndTime: () => <span>1 - 1:05</span>,
}));
jest.mock('modules/media-player', () => ({
    sendTimeChangeRequest: jest.fn((tape, time) => ({
        type: 'sendTimeChangeRequest',
        tape,
        time,
    })),
}));
jest.mock('modules/routes', () => ({
    LinkOrA: ({ project, to, className, params, onLinkClick, children }) => (
        <a
            href={`#/${to}`}
            className={className}
            data-project={project?.shortname}
            data-params={params}
            onClick={onLinkClick}
        >
            {children}
        </a>
    ),
}));
jest.mock('react-redux', () => ({ useDispatch: jest.fn() }));
jest.mock('../map-references/useMapReferences', () => jest.fn());

const dispatch = jest.fn();

beforeEach(() => {
    jest.clearAllMocks();
    useDispatch.mockReturnValue(dispatch);
    useProjectDetail.mockReturnValue({
        project: { id: 2, shortname: 'other' },
    });
    useMapReferences.mockReturnValue({
        isLoading: false,
        referenceGroups: [
            {
                id: 1,
                name: 'Place',
                references: [
                    {
                        id: 10,
                        project_id: 2,
                        archive_id: 'o001',
                        display_name: 'Ada L.',
                    },
                ],
            },
        ],
        segmentRefGroups: [
            {
                archive_id: 'o001',
                display_name: 'Ada L.',
                refs: [
                    {
                        id: 11,
                        project_id: 2,
                        archive_id: 'o001',
                        tape_nbr: 1,
                        time: 65,
                        transcript_coupled: 1,
                    },
                ],
            },
        ],
        numSegmentRefs: 1,
    });
});

test('passes each reference project to LinkOrA for interview and segment links', () => {
    render(<SearchMapPopup title="Berlin" registryEntryId={5} />);

    expect(useProjectDetail).toHaveBeenCalledWith(2);
    const interviewLink = screen
        .getAllByText('Ada L. (o001)')
        .find((element) => element.tagName === 'A');
    expect(interviewLink).toHaveAttribute('data-project', 'other');
    expect(interviewLink).toHaveAttribute('href', '#/interviews/o001');

    const segmentLink = screen.getByText('1 - 1:05').closest('a');
    expect(segmentLink).toHaveAttribute('data-project', 'other');
    expect(segmentLink).toHaveAttribute('data-params', 'tape=1&time=0h01m05s');

    fireEvent.click(segmentLink);
    expect(setArchiveId).toHaveBeenCalledWith('o001');
    expect(sendTimeChangeRequest).toHaveBeenCalledWith(1, 65);
    expect(dispatch).toHaveBeenCalled();
});
