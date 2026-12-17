import { renderHook } from '@testing-library/react';
import { fetcher } from 'modules/api';
import { useMapReferenceTypes } from 'modules/map';
import { useProject } from 'modules/routes';
import { useSelector } from 'react-redux';
import useSWRImmutable from 'swr/immutable';

import useMapReferences from './useMapReferences';

jest.mock('modules/api', () => ({ fetcher: jest.fn() }));
jest.mock('modules/archive', () => ({ getEditView: jest.fn() }));
jest.mock('modules/map', () => ({
    sortByReferenceTypeOrder: jest.fn(),
    useMapReferenceTypes: jest.fn(),
}));
jest.mock('modules/query-string', () => ({
    useSearchParams: () => ({
        facets: {},
        yearOfBirthMin: 1900,
        yearOfBirthMax: 2000,
    }),
}));
jest.mock('modules/routes', () => ({
    useProject: jest.fn(),
    usePathBase: () => '/pilot/en',
}));
jest.mock('modules/user', () => ({ getIsLoggedIn: jest.fn() }));
jest.mock('react-redux', () => ({ useSelector: jest.fn() }));
jest.mock('swr/immutable', () => jest.fn());
jest.mock('../selectors', () => ({ getMapFilter: jest.fn() }));

const interviewReference = {
    id: 7,
    archive_id: 'arc001',
    first_name: 'Ada',
    last_name: 'Lovelace',
    registry_reference_type_id: null,
};
const segmentReference = {
    id: 8,
    archive_id: 'arc001',
    first_name: 'Ada',
    last_name: 'Lovelace',
    tape_nbr: 1,
    time: 2,
};

beforeEach(() => {
    jest.clearAllMocks();
    useProject.mockReturnValue({ project: { is_umbrella: true } });
    useMapReferenceTypes.mockReturnValue({ referenceTypes: [] });
    useSelector.mockReturnValue(null);
    useSWRImmutable.mockReturnValue({
        data: {
            interview_references: [interviewReference],
            segment_references: [segmentReference],
        },
    });
});

test('groups all umbrella interview references without reference types and keeps segment references', () => {
    const { result } = renderHook(() => useMapReferences(42));

    expect(useSWRImmutable).toHaveBeenCalledWith(
        expect.stringContaining('/pilot/en/searches/map_references/42?'),
        fetcher
    );
    expect(result.current.referenceGroups).toEqual([
        {
            id: 'references',
            name: '',
            references: [interviewReference],
        },
    ]);
    expect(result.current.segmentRefGroups).toHaveLength(1);
    expect(result.current.numSegmentRefs).toBe(1);
});
