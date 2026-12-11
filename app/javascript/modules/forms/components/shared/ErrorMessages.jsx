import { useI18n } from 'modules/i18n';
import PropTypes from 'prop-types';

/**
 * Summarizes visible field errors using the form's default text-input type.
 * @param {Object} props - Field definitions, validation errors, and translation scope.
 * @returns {React.ReactElement|null} Visible errors, or nothing when none apply.
 */
export default function ErrorMessages({ elements, errors, scope }) {
    const { t } = useI18n();
    const invalidElements = elements.filter(
        (element) => !element.hidden && errors[element.attribute]
    );

    if (invalidElements.length === 0) return null;

    return (
        <div className="notifications">
            <h5>{t('modules.registration.messages.header')}</h5>
            <ul>
                {invalidElements.map((element) => {
                    const key =
                        element.labelKey ||
                        `activerecord.attributes.${scope}.${element.attribute}`;
                    let elementType = element.elementType || 'text_input';
                    if (elementType === 'input') {
                        elementType = `${element.type || 'text'}_input`;
                    }

                    return (
                        <li key={element.attribute}>
                            <b>{element.label ? element.label : t(key)}: </b>
                            {element.individualErrorMsg
                                ? t(
                                      `activerecord.errors.models.${scope}.attributes.${element.attribute}.${element.individualErrorMsg}`
                                  )
                                : t(
                                      `activerecord.errors.default.${elementType}`
                                  )}
                        </li>
                    );
                })}
            </ul>
        </div>
    );
}

ErrorMessages.propTypes = {
    elements: PropTypes.arrayOf(PropTypes.object),
    errors: PropTypes.object,
    scope: PropTypes.string,
};
