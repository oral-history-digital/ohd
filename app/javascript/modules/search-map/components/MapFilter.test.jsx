/* eslint-disable react/prop-types */
import { render, screen } from '@testing-library/react';
import { useMapReferenceTypes } from 'modules/map';
import { useProject } from 'modules/routes';

import useMapFilter from '../map-filter/useMapFilter';
import MapFilter from './MapFilter';

jest.mock('modules/i18n', () => ({ useI18n: () => ({ t: (key) => key }) }));
jest.mock('modules/map', () => ({
    MARKER_COLOR_MULTIPLE_TYPES: 'black',
    useMapReferenceTypes: jest.fn(),
}));
jest.mock('modules/routes', () => ({ useProject: jest.fn() }));
jest.mock('modules/ui', () => ({
    Checkbox: ({ name, checked, onChange }) => (
        <input
            type="checkbox"
            name={name}
            checked={checked}
            onChange={onChange}
        />
    ),
}));
jest.mock('../map-filter/useMapFilter', () => jest.fn());

const initializeMapFilter = jest.fn();
const toggleMapFilter = jest.fn();

beforeEach(() => {
    jest.clearAllMocks();
    useMapReferenceTypes.mockReturnValue({
        referenceTypes: [{ id: 1, name: 'Place' }],
    });
    useMapFilter.mockReturnValue({
        locationTypes: [
            {
                id: 1,
                name: 'Place',
                color: 'red',
                locationCount: 2,
                filterIsSet: true,
            },
        ],
    });
});

test('hides the reference type filter for the umbrella project and skips initialization', () => {
    useProject.mockReturnValue({ project: { is_umbrella: true } });
    const { container } = render(
        <MapFilter
            initializeMapFilter={initializeMapFilter}
            toggleMapFilter={toggleMapFilter}
        />
    );
    expect(container).toBeEmptyDOMElement();
    expect(initializeMapFilter).not.toHaveBeenCalled();
    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument();
});

test('renders and initializes the reference type filter for regular projects', () => {
    useProject.mockReturnValue({ project: { is_umbrella: false } });
    render(
        <MapFilter
            initializeMapFilter={initializeMapFilter}
            toggleMapFilter={toggleMapFilter}
        />
    );
    expect(initializeMapFilter).toHaveBeenCalledWith(['1']);
    expect(screen.getByRole('checkbox')).toBeChecked();
});
