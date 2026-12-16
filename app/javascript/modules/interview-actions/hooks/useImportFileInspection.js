import { useEffect, useState } from 'react';

import { postImportRequest } from '../utils';

/**
 * Inspects a selected import file, returning speaker labels and file-format diagnostics.
 * Cancels obsolete inspections when the file, project, or interview changes.
 * @param {string} pathBase - Project and locale prefix.
 * @param {string} resource - Import resource name.
 * @param {string} scope - Multipart parameter scope.
 * @param {string} archiveId - Public destination interview identifier.
 * @param {File|null} file - Selected upload.
 * @returns {Object} Discovered speakers, file-format issues, loading state, and an inspection-failure flag.
 */
export function useImportFileInspection(
    pathBase,
    resource,
    scope,
    archiveId,
    file
) {
    const [result, setResult] = useState({
        speakers: null,
        isLoading: false,
        error: false,
        issues: [],
    });

    useEffect(() => {
        const controller = new AbortController();
        let active = true;
        setResult({
            speakers: null,
            isLoading: Boolean(file),
            error: false,
            issues: [],
        });

        if (file) {
            postImportRequest(
                pathBase,
                resource,
                'speakers',
                { [scope]: { archive_id: archiveId, data: file } },
                controller.signal
            )
                .then(async (response) => {
                    const json = await response.json();
                    const wrongFileIssues =
                        response.status === 422 && Array.isArray(json.issues)
                            ? json.issues.filter((issue) =>
                                  [
                                      'file.edit_table_in_transcript',
                                      'file.transcript_in_edit_table',
                                  ].includes(issue?.code)
                              )
                            : [];
                    if (wrongFileIssues.length) {
                        if (active) {
                            setResult({
                                speakers: null,
                                isLoading: false,
                                error: false,
                                issues: wrongFileIssues.map((issue) => ({
                                    code: issue.code,
                                    params: issue.params || {},
                                    location: issue.location || {},
                                })),
                            });
                        }
                        return;
                    }
                    if (
                        response.status !== 200 ||
                        !Array.isArray(json.speakers) ||
                        !json.speakers.every(
                            (label) => typeof label === 'string'
                        )
                    ) {
                        throw new Error('Invalid speaker response');
                    }
                    if (active) {
                        setResult({
                            speakers: json.speakers,
                            isLoading: false,
                            error: false,
                            issues: [],
                        });
                    }
                })
                .catch(() => {
                    if (active) {
                        setResult({
                            speakers: null,
                            isLoading: false,
                            error: true,
                            issues: [],
                        });
                    }
                });
        }

        return () => {
            active = false;
            controller.abort();
        };
    }, [pathBase, resource, scope, archiveId, file]);

    return result;
}
