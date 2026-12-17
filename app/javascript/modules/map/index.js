export {
    MARKER_COLOR_MULTIPLE_TYPES,
    MARKER_COLOR_SEGMENT_TYPE,
} from './constants';

export { default as MapComponent } from './components/MapComponent';

export { default as useMapReferenceTypes } from './hooks/useMapReferenceTypes';

export { default as transformIntoMarkers } from './transformers/transformIntoMarkers';
export { default as referenceTypesToColorMap } from './transformers/referenceTypesToColorMap';
export { default as sortByReferenceTypeOrder } from './transformers/sortByReferenceTypeOrder';
