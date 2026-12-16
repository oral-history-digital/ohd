import { useEffect, useState } from 'react';

import { Element } from 'modules/forms';
import PropTypes from 'prop-types';

/**
 * Prefills a contributor designation from the selected person's initials until edited.
 *
 * @param {Object} props - Form field callbacks, contributor data, and available people.
 * @returns {React.ReactElement} Editable designation with its form label.
 */
export default function SpeakerDesignationField({
    attribute,
    scope,
    value,
    data,
    formValues,
    people,
    handleChange,
    touchField,
    labelPosition,
}) {
    const [manuallyEdited, setManuallyEdited] = useState(
        Boolean(value?.trim())
    );
    const personId = formValues.person_id ?? data?.person_id;
    const initials = people?.[personId]?.initials || '';
    const designation = manuallyEdited ? (value ?? '') : initials;

    useEffect(() => {
        if (!manuallyEdited && value !== initials) {
            handleChange(attribute, initials);
        }
    }, [attribute, handleChange, initials, manuallyEdited, value]);

    const id = `${scope}_${attribute}`;
    return (
        <Element
            scope={scope}
            attribute={attribute}
            htmlFor={id}
            labelPosition={labelPosition}
            elementType="text_input"
        >
            <input
                id={id}
                name={attribute}
                className="Input"
                type="text"
                value={designation}
                onChange={(event) => {
                    setManuallyEdited(true);
                    handleChange(attribute, event.target.value);
                }}
                onBlur={() => touchField(attribute)}
            />
        </Element>
    );
}

SpeakerDesignationField.propTypes = {
    attribute: PropTypes.string.isRequired,
    scope: PropTypes.string.isRequired,
    value: PropTypes.string,
    data: PropTypes.object,
    formValues: PropTypes.object.isRequired,
    people: PropTypes.object,
    handleChange: PropTypes.func.isRequired,
    touchField: PropTypes.func.isRequired,
    labelPosition: PropTypes.oneOf(['above', 'beside']),
};
