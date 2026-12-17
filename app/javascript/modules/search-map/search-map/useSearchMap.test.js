import { renderHook } from '@testing-library/react';
import { useMapReferenceTypes } from 'modules/map';
import { useProject } from 'modules/routes';
import { useSelector } from 'react-redux';

import useMapLocations from '../useMapLocations';
import useSearchMap from './useSearchMap';

jest.mock('modules/map', () => ({
    MARKER_COLOR_MULTIPLE_TYPES: 'black',
    MARKER_COLOR_SEGMENT_TYPE: '#1f91d6',
    referenceTypesToColorMap: jest.fn(),
    transformIntoMarkers: jest.requireActual(
        '../../map/transformers/transformIntoMarkers'
    ).default,
    useMapReferenceTypes: jest.fn(),
}));
jest.mock('modules/routes', () => ({ useProject: jest.fn() }));
jest.mock('react-redux', () => ({ useSelector: jest.fn() }));
jest.mock('../useMapLocations', () => jest.fn());

beforeEach(() => {
    jest.clearAllMocks();
    useProject.mockReturnValue({ project: { is_umbrella: true } });
    useSelector.mockReturnValue(null);
    useMapReferenceTypes.mockReturnValue({
        referenceTypes: [{ id: 'segment', name: 'Mentions', color: 'green' }],
    });
    useMapLocations.mockReturnValue({
        locations: [
            {
                id: 5,
                lat: 52.52,
                lon: 13.4,
                labels: { en: 'Berlin' },
                ref_types: { references: 2 },
            },
        ],
    });
});

test('builds umbrella markers with one uniform color without requiring a reference-type filter', () => {
    const { result } = renderHook(() => useSearchMap());

    expect(result.current.isLoading).toBe(false);
    expect(result.current.markers).toHaveLength(1);
    expect(result.current.markers[0]).toMatchObject({
        id: 5,
        lat: 52.52,
        long: 13.4,
        numReferences: 2,
        numMetadataReferences: 2,
        numSegmentReferences: 0,
        color: 'green',
    });
});
