import { useEffect } from 'react';

import { setArchiveId } from 'modules/archive';
import { useProjectDetail } from 'modules/data';
import { useI18n } from 'modules/i18n';
import { TapeAndTime } from 'modules/interview-helpers';
import { sendTimeChangeRequest } from 'modules/media-player';
import { LinkOrA } from 'modules/routes';
import { Spinner } from 'modules/spinners';
import { formatTimecode } from 'modules/utils';
import PropTypes from 'prop-types';
import { useDispatch } from 'react-redux';

import useMapReferences from '../map-references/useMapReferences';

/**
 * Renders a map popup reference link using the linked project's domain routing.
 *
 * @param {Object} props - Reference link properties.
 * @param {number} props.projectId - Project ID of the referenced interview.
 * @param {string} props.archiveId - Public interview identifier.
 * @param {string} [props.className] - CSS classes for the link.
 * @param {string} [props.params] - Optional query string appended to the URL.
 * @param {Function} [props.onLinkClick] - Called before navigating within the SPA.
 * @param {React.ReactNode} props.children - Link content.
 * @returns {React.ReactElement} Link or plain text while the project is unavailable.
 */
function MapPopupLink({
    projectId,
    archiveId,
    className,
    params,
    onLinkClick,
    children,
}) {
    const { project } = useProjectDetail(projectId);

    return (
        <LinkOrA
            project={project}
            to={`interviews/${archiveId}`}
            className={className}
            params={params}
            onLinkClick={onLinkClick}
        >
            {children}
        </LinkOrA>
    );
}

MapPopupLink.propTypes = {
    projectId: PropTypes.number,
    archiveId: PropTypes.string.isRequired,
    className: PropTypes.string,
    params: PropTypes.string,
    onLinkClick: PropTypes.func,
    children: PropTypes.node.isRequired,
};

export default function SearchMapPopup({
    title,
    registryEntryId,
    onUpdate = (f) => f,
}) {
    const { t } = useI18n();
    const dispatch = useDispatch();

    const {
        isLoading,
        referenceGroups,
        segmentRefGroups,
        numSegmentRefs,
        error,
    } = useMapReferences(registryEntryId);

    // Should run when references is updated.
    useEffect(() => {
        onUpdate();
    }, [referenceGroups]);

    function handleClick(archiveId, tape, time, transcriptCoupled) {
        dispatch(setArchiveId(archiveId));
        transcriptCoupled && dispatch(sendTimeChangeRequest(tape, time));
    }

    if (error) {
        return <p>{error.message}</p>;
    }

    return (
        <div className="MapPopup">
            <h3 className="MapPopup-heading">{title}</h3>
            {isLoading ? (
                <Spinner size="small" />
            ) : (
                referenceGroups.map((group) => (
                    <div key={group.id}>
                        {group.name && (
                            <h4 className="MapPopup-subHeading">
                                {group.name} ({group.references.length})
                            </h4>
                        )}
                        <ul className="MapPopup-list">
                            {group.references.map((ref) => (
                                <li key={ref.id}>
                                    <MapPopupLink
                                        projectId={ref.project_id}
                                        archiveId={ref.archive_id}
                                        className="MapPopup-link"
                                    >
                                        {`${ref.display_name} (${ref.archive_id})`}
                                    </MapPopupLink>
                                </li>
                            ))}
                        </ul>
                    </div>
                ))
            )}
            {segmentRefGroups?.length > 0 && (
                <>
                    <h4 className="MapPopup-subHeading">
                        {t('modules.map.mentions')} ({numSegmentRefs})
                    </h4>
                    <ul className="MapPopup-list">
                        {segmentRefGroups.map((refGroup) => (
                            <li key={refGroup.archive_id}>
                                <h5 className="MapPopup-subSubHeading">
                                    {`${refGroup.display_name} (${refGroup.archive_id})`}
                                </h5>

                                <ul className="MapPopup-list">
                                    {refGroup.refs.map((ref) => (
                                        <li key={ref.id}>
                                            <MapPopupLink
                                                projectId={ref.project_id}
                                                archiveId={ref.archive_id}
                                                className="MapPopup-link MapPopup-link--small"
                                                params={`tape=${ref.tape_nbr}&time=${formatTimecode(ref.time, true)}`}
                                                onLinkClick={() =>
                                                    handleClick(
                                                        ref.archive_id,
                                                        ref.tape_nbr,
                                                        ref.time,
                                                        ref.transcript_coupled
                                                    )
                                                }
                                            >
                                                <TapeAndTime
                                                    tape={ref.tape_nbr}
                                                    time={ref.time}
                                                    transcriptCoupled={
                                                        ref.transcript_coupled
                                                    }
                                                />
                                            </MapPopupLink>
                                        </li>
                                    ))}
                                </ul>
                            </li>
                        ))}
                    </ul>
                </>
            )}
        </div>
    );
}

SearchMapPopup.propTypes = {
    registryEntryId: PropTypes.number.isRequired,
    title: PropTypes.string.isRequired,
    onUpdate: PropTypes.func.isRequired,
};
