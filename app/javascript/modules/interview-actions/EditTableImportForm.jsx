import { useState } from 'react';

import { CONTRIBUTION_TYPES_SPEAKING } from 'modules/constants';
import { useI18n } from 'modules/i18n';
import { InlineNotification } from 'modules/ui';
import PropTypes from 'prop-types';

import ImportForm from './ImportForm';

/**
 * Configures CSV edit-table imports using the shared validation and queue flow.
 * @param {Object} props - Interview data, template, and mutation/modal callbacks.
 * @returns {React.ReactElement} Edit-table import controls and feedback.
 */
export default function EditTableImportForm({
    archiveId,
    interview,
    submitData,
    onCancel,
    template,
}) {
    const { t } = useI18n();
    const [onlyReferences, setOnlyReferences] = useState(false);
    const contributions = Object.values(interview.contributions)
        .filter((contribution) =>
            CONTRIBUTION_TYPES_SPEAKING.includes(contribution.contribution_type)
        )
        .map((contribution) => ({
            id: contribution.id,
            person_id: contribution.person_id,
            speaker_designation: contribution.speaker_designation,
        }));

    return (
        <ImportForm
            scope="edit_table"
            resource="edit_tables"
            submitData={submitData}
            onCancel={onCancel}
            template={template}
            submitText="edit.upload_edit_table.title"
            labelPosition="above"
            values={{
                archive_id: archiveId,
                skip_invalid_register_links: false,
                contributions_attributes: contributions,
            }}
            elements={[
                {
                    attribute: 'data',
                    elementType: 'input',
                    type: 'file',
                    accept: '.csv',
                    validate: (value) => value instanceof File,
                },
                {
                    elementType: 'switch',
                    help: 'import_edit_table.only_references',
                    attribute: 'only_references',
                    handlechangecallback: (_name, checked) =>
                        setOnlyReferences(checked),
                },
                {
                    elementType: 'switch',
                    attribute: 'skip_invalid_register_links',
                    help: 'import_edit_table.skip_invalid_register_links',
                },
                {
                    elementType: 'speakerDesignationInputs',
                    attribute: 'contributions_attributes',
                    value: contributions,
                },
            ]}
        >
            {onlyReferences ? (
                <p className="explanation">
                    {t('import_validation.scope.edit_table_references')}
                </p>
            ) : (
                <InlineNotification
                    variant="warning"
                    description={t(
                        'import_validation.scope.edit_table_replace'
                    )}
                    role="status"
                    isClosable={false}
                />
            )}
        </ImportForm>
    );
}

EditTableImportForm.propTypes = {
    archiveId: PropTypes.string.isRequired,
    interview: PropTypes.object.isRequired,
    submitData: PropTypes.func.isRequired,
    onCancel: PropTypes.func.isRequired,
    template: PropTypes.node,
};
