import curry from 'lodash.curry';
import flow from 'lodash.flow';
import {
    MARKER_COLOR_SEGMENT_TYPE,
    referenceTypesToColorMap,
    transformIntoMarkers,
    useMapReferenceTypes,
} from 'modules/map';
import { useProject } from 'modules/routes';
import { useSelector } from 'react-redux';

import { getMapFilter } from '../selectors';
import useMapLocations from '../useMapLocations';
import filterLocations from './filterLocations';
import filterReferenceTypes from './filterReferenceTypes';
import sortMarkers from './sortMarkers';

/**
 * Combines location data, reference colors, and selected filters into search markers.
 *
 * @returns {Object} Markers, loading status, and location or reference-type errors.
 */
export default function useSearchMap() {
    const filter = useSelector(getMapFilter);
    const { project } = useProject() || {};
    const isUmbrella = Boolean(project?.is_umbrella);

    const { referenceTypes, error: referenceTypesError } =
        useMapReferenceTypes();
    const { locations, error: locationsError } = useMapLocations();

    let markers = [];
    if (referenceTypes && locations && (filter || isUmbrella)) {
        let transformData;
        if (isUmbrella) {
            const fallbackColor =
                referenceTypes.find((type) => type.id === 'segment')?.color ||
                MARKER_COLOR_SEGMENT_TYPE;
            const colorMap = new Map();
            locations.forEach((location) => {
                Object.keys(location.ref_types || {}).forEach((key) => {
                    colorMap.set(key, fallbackColor);
                });
            });
            colorMap.set('segment', fallbackColor);
            transformData = flow(
                filterLocations,
                curry(transformIntoMarkers)(colorMap),
                sortMarkers
            );
        } else {
            const colorMap = referenceTypesToColorMap(referenceTypes);
            transformData = flow(
                curry(filterReferenceTypes)(filter),
                filterLocations,
                curry(transformIntoMarkers)(colorMap),
                sortMarkers
            );
        }
        markers = transformData(locations);
    }

    return {
        isLoading: !(referenceTypes && locations),
        markers,
        error: referenceTypesError || locationsError,
    };
}
