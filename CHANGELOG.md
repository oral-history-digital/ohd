# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.14.2] - 2026-12-16

### Fixed

- fix: import contributors ([#203](https://github.com/oral-history-digital/ohd/pull/203))

### Changed

- #726 metadata im-/export ([#198](https://github.com/oral-history-digital/ohd/pull/198))
- chore(segments): add duplicate segment timestamp audit task with CSV export ([7f955794a](https://github.com/oral-history-digital/ohd/commit/7f955794ad2ab2790e55c8e775493a245ae5a822))

## [2.14.1] - 2026-12-14

### Fixed

- fix(deploy): update DataCite password handling in environment files ([7d574bb88](https://github.com/oral-history-digital/ohd/commit/7d574bb8886c08b8ecf1bd55a7be4d9488cbe010))

### Changed

- chore: update exported translation strings ([9fe34874c](https://github.com/oral-history-digital/ohd/commit/9fe34874c7bea6de94e270930b8d7481997824af))

## [2.14.0] - 2026-12-14

### Added

- feat: add kamal deploy ([#199](https://github.com/oral-history-digital/ohd/pull/199))
- feat: improve transcript import handling in UI ([#193](https://github.com/oral-history-digital/ohd/pull/193))
- feat: improve timecode handling ([#189](https://github.com/oral-history-digital/ohd/pull/189))
- Add `nl` to project detail `locale` enum in OpenAPI contract ([#197](https://github.com/oral-history-digital/ohd/pull/197))
- added nl-translations, enabled nl as available locale ([9248b3334](https://github.com/oral-history-digital/ohd/commit/9248b333499e5ec0a858702fcdfbeb088f7463f7))
- add nl default texts (as well as they are in en for now) ([b617c7d4f](https://github.com/oral-history-digital/ohd/commit/b617c7d4f70749522ad803243eb208367de6bb96))
- adding nl openapi definitions ([cbaa2e773](https://github.com/oral-history-digital/ohd/commit/cbaa2e77304737d74814a786a3f8c04263a54a1e))
- editable accessibility pages ([5a0e374d4](https://github.com/oral-history-digital/ohd/commit/5a0e374d4f7b06223ea8ad7c318317cc9733c971))
- add dotenv gem ([6d8ffd958](https://github.com/oral-history-digital/ohd/commit/6d8ffd9582ff5278fb7969bfb437306f2c826690))
- add breadcrump to accessibility page ([803583487](https://github.com/oral-history-digital/ohd/commit/8035834878959d5ce3284a88e0c39f7052af12e9))

### Changed

- updating some gems ([92188d975](https://github.com/oral-history-digital/ohd/commit/92188d9758428fdb8813ecd7d407cc7bd1dbc456))
- set dir=auto on TextPages ([8ff9b9bdf](https://github.com/oral-history-digital/ohd/commit/8ff9b9bdfe12e435d7b79b84a979123f53143338))

### Fixed

- fix(styles): keep page margins when no media player is shown ([bd81edda7](https://github.com/oral-history-digital/ohd/commit/bd81edda71f56f9486225547aecf042b15a2a258))
- fix reset password mail template ([dff355f54](https://github.com/oral-history-digital/ohd/commit/dff355f543a77cea2636b633828a506c8c90f6fb))
- Fix Rails CI dependency incompatibilities ([#196](https://github.com/oral-history-digital/ohd/pull/196))
- Fix Rails CI session resets with Chrome 158 ([#195](https://github.com/oral-history-digital/ohd/pull/195))
- Normdata fixes ([#185](https://github.com/oral-history-digital/ohd/pull/185))
- do not find interviews by signature_original in metadata_import (they might be doubled now) ([b4c9fc43a](https://github.com/oral-history-digital/ohd/commit/b4c9fc43a2d2d756af736a8b5b54608c789e35fd))

## [2.13.3] - 2026-11-26

### Changed

- add identify_description to oai initializer ([#188](https://github.com/oral-history-digital/ohd/pull/188))
- added foreman to Gemfile, updated thor ([6ba654f6a](https://github.com/oral-history-digital/ohd/commit/6ba654f6abfc9c14f3536ba1eeecc78524319c59))

### Fixed

- fix(transcript): show empty segments in edit view ([e57dbadfe](https://github.com/oral-history-digital/ohd/commit/e57dbadfeaee0f1a21c3aebb4c84748b4913d215))
- fix(deploy): pin Bundler 2.5.22 for staging Passenger ([d656cc75d](https://github.com/oral-history-digital/ohd/commit/d656cc75d024474ed5f8c63c206d33ae6135f877))

## [2.13.2] - 2026-11-23

### Fixed

- fix(docker): remove duplicate runtime package install ([feebd60ba](https://github.com/oral-history-digital/ohd/commit/feebd60ba1e5c8be12edeb633408c399e9aeaa75))

## [2.13.1] - 2026-11-23

### Changed

- chore(ruby): upgrade to 3.3.14 and centralize version definition ([#191](https://github.com/oral-history-digital/ohd/pull/191))
- pin github workflows to ubuntu-24.04 (latest would need newer ruby versions) ([ab60ed435](https://github.com/oral-history-digital/ohd/commit/ab60ed435b1cc49de342fd37e5a8a26527e8f491))
- feat(docker): add labels to Docker image for service identification ([6465f2990](https://github.com/oral-history-digital/ohd/commit/6465f2990e0dd4e789290463a70da817a2e1e802))

### Fixed

- fix(collections): scope archive listings to the current project ([#186](https://github.com/oral-history-digital/ohd/pull/186))
- fix: harden against no method errors ([#187](https://github.com/oral-history-digital/ohd/pull/187))
- fix(collections): prevent cross-project reassignment ([#190](https://github.com/oral-history-digital/ohd/pull/190))
- disable DOI registering unless admin #738 ([a6310b113](https://github.com/oral-history-digital/ohd/commit/a6310b1135a09d06547d13ead9bbc52fc3587478))
- fixing AdminRecord test ([fe7e6af64](https://github.com/oral-history-digital/ohd/commit/fe7e6af64d6ece8c4a59aa422df1ad1f14a43f4c))

## [2.13.0] - 2026-11-09

### Added

- feat(collections): add collection logos ([#184](https://github.com/oral-history-digital/ohd/pull/184))

### Fixed

- fix(interviews): refresh stale homepage examples ([#181](https://github.com/oral-history-digital/ohd/pull/181))

### Changed

- chore: improve task for normalization of existing timecodes ([#183](https://github.com/oral-history-digital/ohd/pull/183))
- chore: update frontend packages ([#182](https://github.com/oral-history-digital/ohd/pull/182))

## [2.12.0] - 2026-11-04

### Added

- feat: strengthen project-loading system coverage and fix export and registration bugs ([#164](https://github.com/oral-history-digital/ohd/pull/164))
- feat: extend playback rates and controls ([#176](https://github.com/oral-history-digital/ohd/pull/176))
- feat: add v2 API project lists endpoint ([#167](https://github.com/oral-history-digital/ohd/pull/167))
- feat: add isolated production frontend checks ([de83409ff](https://github.com/oral-history-digital/ohd/commit/de83409ff0588719a494d18976b1eea03c72fbc0))
- feat: add RuboCop configuration and integrate into development environment ([1c6ccfab8](https://github.com/oral-history-digital/ohd/commit/1c6ccfab80da37465a3a49be828ac15db2fad28b))
- add EventType permissions to Archivmanagement-role for new projects ([68b6bc3b4](https://github.com/oral-history-digital/ohd/commit/68b6bc3b4feb36b9d9880ce314753fada910c682))
- added default Event permissions to Archivmanagement ([47af20021](https://github.com/oral-history-digital/ohd/commit/47af20021cf9e4f80b4a5ef7a63052481e8ea2fd))
- adding clamav docker img and conf ([2a54e0f1e](https://github.com/oral-history-digital/ohd/commit/2a54e0f1ead9d6bb76a28b53fc4dd7f5760850ac))

### Changed

- refactor(spinner): replace loader dependency with shared CSS spinner ([#179](https://github.com/oral-history-digital/ohd/pull/179))
- refactor: adjust frontend to projects v2 API ([#173](https://github.com/oral-history-digital/ohd/pull/173))
- refactor: project loading cleanup ([#175](https://github.com/oral-history-digital/ohd/pull/175))
- changing clamav configuration for containers ([5c0fdfa66](https://github.com/oral-history-digital/ohd/commit/5c0fdfa66db1373de893a7c5d45d0dd33ee5e4be))

### Fixed

- fix(security): harden application and update dependencies ([#178](https://github.com/oral-history-digital/ohd/pull/178))
- fix: update solr index in background after content changes ([#177](https://github.com/oral-history-digital/ohd/pull/177))
- feat: improve Redux project loading ([#166](https://github.com/oral-history-digital/ohd/pull/166))
- fix(auth): handle empty logout responses ([0ef199301](https://github.com/oral-history-digital/ohd/commit/0ef19930181ae696d7ea0bb2f943d6f25fa6e995))
- fix(test): correct file names to add system tests for contribution types and interview person editing ([2809eb857](https://github.com/oral-history-digital/ohd/commit/2809eb8574a85f39bfb0db1096b702a6873cf9dd))
- fix(clamav): remove unused clamscan config for containers ([bcf6cb195](https://github.com/oral-history-digital/ohd/commit/bcf6cb19542f5c90b78b904589c666023c85653d))

## [2.11.2] - 2026-10-21

### Changed

- feat: send hint to old email when changing email ([#172](https://github.com/oral-history-digital/ohd/pull/172))

### Fixed

- fix: permission fixes ([#174](https://github.com/oral-history-digital/ohd/pull/174))

## [2.11.1] - 2026-10-15

### Fixed

- fix(auth): explicitly load bcrypt for email OTP ([#170](https://github.com/oral-history-digital/ohd/pull/170))
- fix(search): reindex interviews when archive status changes ([#171](https://github.com/oral-history-digital/ohd/pull/171))
- fix(login): update notification styles to success ([c8459e481](https://github.com/oral-history-digital/ohd/commit/c8459e481f40c75acbaf97a8f320571f68b01952))

## [2.11.0] - 2026-10-06

### Added

- feat: make collection workflow status configurable ([#158](https://github.com/oral-history-digital/ohd/pull/158))
- feat:(solr): support collection-scoped reindexing ([a3bb89b10](https://github.com/oral-history-digital/ohd/commit/a3bb89b108368327361a84e1ec44f7ea40598862))

### Fixed

- fix: avoid recurring project-access and email-confirmation popups ([#163](https://github.com/oral-history-digital/ohd/pull/163))
- fix:(catalog): use short project name in link titles ([2becc9313](https://github.com/oral-history-digital/ohd/commit/2becc9313fbbb1504bd5615cf8b0fbae8b18559a))
- fix: enforce unshared collection visibility ([#165](https://github.com/oral-history-digital/ohd/pull/165))

### Changed

- chore: lib updates ([#162](https://github.com/oral-history-digital/ohd/pull/162))

### Removed

- chore: remove unused assets ([#161](https://github.com/oral-history-digital/ohd/pull/161))

## [2.10.1] - 2026-09-29

### Changed

- chore: update exported translation strings ([76d98b4e7](https://github.com/oral-history-digital/ohd/commit/76d98b4e7512872cc5237ef77088416e7a9d3ba9))

## [2.10.0] - 2026-09-29

### Added

- feat: remove hardcoded umbrella ([#150](https://github.com/oral-history-digital/ohd/pull/150))
- feat: add project display shortname ([#153](https://github.com/oral-history-digital/ohd/pull/153))
- feat: add instance branding ([#155](https://github.com/oral-history-digital/ohd/pull/155))
- feat: translation cleanup ([#157](https://github.com/oral-history-digital/ohd/pull/157))
- feat: remove hardcoded e-mail addresses ([#159](https://github.com/oral-history-digital/ohd/pull/159))

### Fixed

- fix: support all locales during custom-domain session handover ([#160](https://github.com/oral-history-digital/ohd/pull/160))
- add missing method to person to prevent empty landing-page data ([67ae6afe8](https://github.com/oral-history-digital/ohd/commit/67ae6afe8d4af5baf054e68f97950a4137c446b9))
- fallback to de registry_name_translations, also if original is '' ([2b79e102a](https://github.com/oral-history-digital/ohd/commit/2b79e102a82952ed6dcefc89d9e51ed497d822a0))
- #559 prevent annotations on secondary language ([72c981d60](https://github.com/oral-history-digital/ohd/commit/72c981d60e09edddd76c997cac68111543233a28))
- fix edit_table_import ([a9f364083](https://github.com/oral-history-digital/ohd/commit/a9f364083b1c2c93e2d5780c84c2a592d1134c8a))
- #639 fix routing to /conditions, /contact, etc. in locales other than :en, :de ([cdc270dac](https://github.com/oral-history-digital/ohd/commit/cdc270dac78d3646a206a1336b0256c20e114837))
- #534 do not introduce extra new lines when importing biographies ([09572223c](https://github.com/oral-history-digital/ohd/commit/09572223c05659b2682f1bac5ac871c0132a199d))
- #448 fix norm-data provider selection in pagination ([0f606683b](https://github.com/oral-history-digital/ohd/commit/0f606683bbdb7d8eda4bd219384db2f6915edae2))
- fix: resolve restricted interview breadcrumb titles ([daac9f710](https://github.com/oral-history-digital/ohd/commit/daac9f7102d543ae8ebfab2428ff45fc9dad1f03))

### Changed

- refactor: remove hardcoded ohd references in frontend ([#151](https://github.com/oral-history-digital/ohd/pull/151))

## [2.9.1] - 2026-09-18

### Fixed

- fix: show existing project logos in display settings ([#154](https://github.com/oral-history-digital/ohd/pull/154))

## [2.9.0] - 2026-09-16

### Added

- feat: use configured umbrella project ([#145](https://github.com/oral-history-digital/ohd/pull/145))
- added turkish to available locales ([c756dc07c](https://github.com/oral-history-digital/ohd/commit/c756dc07c9596d44ffd1bf6e555fd6c2cec5772e))
- adding turkish default texts ([71205d832](https://github.com/oral-history-digital/ohd/commit/71205d832300796f63b4c249835ccc0440889c8e))
- enable en fallbacks (if en translations loaded) ([4ab921e4f](https://github.com/oral-history-digital/ohd/commit/4ab921e4f4a4a9d7713947a869d48906df7cbf41))
- feat: add confirmation modal ([#144](https://github.com/oral-history-digital/ohd/pull/144))

### Fixed

- fix: library updates ([#140](https://github.com/oral-history-digital/ohd/pull/140))
- fix: update jsdoc to version 4.0.5 and add resolutions for immutable ([#141](https://github.com/oral-history-digital/ohd/pull/141))
- fix: improve test stability ([#147](https://github.com/oral-history-digital/ohd/pull/147))
- fix: prevent race in password recovery email validation ([093187860](https://github.com/oral-history-digital/ohd/commit/093187860496540f28950bb55f1e287a2107b28a))

### Changed

- refactor: admin module ([#139](https://github.com/oral-history-digital/ohd/pull/139))

### Removed

- chore: remove unused files for cleanup ([#148](https://github.com/oral-history-digital/ohd/pull/148))

## [2.8.0] - 2026-09-02

### Added

- feat: make favicons configurable for projects ([#137](https://github.com/oral-history-digital/ohd/pull/137))
- dynamic title and alt on logos ([a5e194f63](https://github.com/oral-history-digital/ohd/commit/a5e194f63040ede7d40e03ca7c9638aded580dc7))

### Changed

- chore: upgrade dompurify to 3.4.14 and remove unused types ([#134](https://github.com/oral-history-digital/ohd/pull/134))
- refactor: use testing library to replace enzyme for tests ([#135](https://github.com/oral-history-digital/ohd/pull/135))
- chore: update jest ([#136](https://github.com/oral-history-digital/ohd/pull/136))

### Fixed

- fix: MFA in docker environments ([#138](https://github.com/oral-history-digital/ohd/pull/138))
- headings do not exist in public and subtitle versions - using orig to display toc ([faee9c975](https://github.com/oral-history-digital/ohd/commit/faee9c975d74db6cfb821ce830148f396129743f))
- fixing #630 - archive colors changing unintentional ([dc5e242c9](https://github.com/oral-history-digital/ohd/commit/dc5e242c957b6d5123c53f0a7a855780b21f2335))
- fix cmdi export after manager column was replaced by managers ([851399311](https://github.com/oral-history-digital/ohd/commit/8513993110df8fbe44575b9069a37baeb0a9514d))

## [2.7.2] - 2026-08-13

### Fixed

- fix: skip interview permissions whose interview has been deleted
- fix: skip user roles whose role or whose role's project has been deleted
- fix role creation task
- fix: use current project when adding translations in maintenance task

## [2.7.1] - 2026-08-10

### Fixed

- adding some maintenance tasks for projects (just copied from project_creator)

## [2.7.0] - 2026-08-06

### Added

- feat: add column and filter for mfa
- feat: add filter for archive manager role
- feat: add superuser filter

### Changed

- refactor(latex): escape raw text at render boundary
- feat: improve styles of UserTable

### Fixed

- fix: keep query string when redirecting to project default locale
- fix(workbook): hydrate missing projects for workbook item display
- fix(latex): make sure all strings are escaped once
- fix: correctly display user_projects
- fix: correctly display project access data for user
- fix: load projects via SWR instead of redux
- fix: hide permission column for ohd
- fix: handle missing project
- fix: correctly reset language filter

## [2.6.4] - 2026-07-30

### Fixed

- fix: avoid NoMethodError when checking task permissions for non-interview records
- fix: avoid NoMethodError in ref_tree.json when segment has no tape
- fix: skip unknown keys in interview update serializer
- fix: reject unknown locales outside the portal domain

## [2.6.3] - 2026-07-23

### Fixed

- fix: inject locale into unauthenticated redirect url
- fix: guard passkey verify against unknown credential
- fix: return 404 for unknown project shortname
- fix: refresh blob checksum after writing IPTC metadata
- fix: guard archive_search sort and order params against invalid values
- fix: wait for project hydration before rendering Layout children
- fix(auth): split logged-in and project-access AuthShow gates
- fix production Bugsink DSN
- fix: relax rexml pin to drop strscan dependency

## [2.6.2] - 2026-07-15

### Added

- add message when email changed

### Changed

- hide DOI register link per default
- project creation defaults changed
- changing some project cache keys
- updated schema

### Fixed

- fix: return 404 instead of 500 for unknown short URLs
- prevent DOI registration of unshared objects
- oai url for interviews with project.default_locale
- default restricted interview texts in :en for all except :de locales
- fix color setting in project creator
- better SQL with registry_name fallback in de in scope for_tree
- fallback to :de on registry_entry_tree
- do not check for task permissions on project records
- fix: use separate Sentry DSN for staging and production

## [2.6.1] - 2026-06-23

### Fixed

- fix: access config project loading ([#128](https://github.com/oral-history-digital/ohd/pull/128))

## [2.6.0] - 2026-06-22

### Added

- feat: dockerize app ([#126](https://github.com/oral-history-digital/ohd/pull/126))

### Changed

- chore: update exported translation strings ([ab3c4eb38](https://github.com/oral-history-digital/ohd/commit/ab3c4eb38174ed3df3ffbb5d8daba06430fb18b5))

## [2.5.0] - 2026-06-18

### Added

- feat: add notes field ([#119](https://github.com/oral-history-digital/ohd/pull/119))
- feat: add export for interview statistics ([#120](https://github.com/oral-history-digital/ohd/pull/120))
- Add error tracking for Rails backend ([7ae5e8c4e](https://github.com/oral-history-digital/ohd/commit/7ae5e8c4e6e6695fac0205765b45f9f5d0a9c822))
- refactor: reduce initial redux state ([#127](https://github.com/oral-history-digital/ohd/pull/127))

### Changed

- chore: update exported translation strings ([b9342823e](https://github.com/oral-history-digital/ohd/commit/b9342823edff61c82754061158b3a1a887629fa0))

### Fixed

- fix doi url ([474499d39](https://github.com/oral-history-digital/ohd/commit/474499d39350f4ef1337bc26766fc9c7c23d685c))
- project title also in :en in datacite xmls ([b7b587536](https://github.com/oral-history-digital/ohd/commit/b7b587536d212fa477596436626260d7821f0495))
- fix: handle missing DOI prefix ([e36242dd2](https://github.com/oral-history-digital/ohd/commit/e36242dd2b94b3846e13ce563fcbfdd37f63c00f))
- do not split transcripts if no speaker ([7d6a6b7ed](https://github.com/oral-history-digital/ohd/commit/7d6a6b7ed433934ce966ffd5aee5339b7086853f))
- always use :en catalog url for doi ([6fc071567](https://github.com/oral-history-digital/ohd/commit/6fc071567ac34e92d9c7554997dca793a86c5599))
- archive title always in de as well in oai ([4094f4723](https://github.com/oral-history-digital/ohd/commit/4094f472325d8e04c18597aa182fc108bb4f11a4))
- collection form with base-locales :de, :en ([becdaf0a7](https://github.com/oral-history-digital/ohd/commit/becdaf0a733b131b4886affd1e14bdff8e893f0e))
- fix: correct appellation display ([#125](https://github.com/oral-history-digital/ohd/pull/125))
- fix: add missing locales to mail templates and update ([#124](https://github.com/oral-history-digital/ohd/pull/124))

## [2.4.2] - 2026-06-10

### Added

- test: add unit tests for explorerSearchParams utility functions ([7d32578eb](https://github.com/oral-history-digital/ohd/commit/7d32578ebe379ef84919aded979eb8a3a81237b9))

### Changed

- update oai_repository gem ([190c4272b](https://github.com/oral-history-digital/ohd/commit/190c4272bb32648f92cd79df86069987ed04a14d))
- mv special registry-entry getter to application_record ([1ce4240c3](https://github.com/oral-history-digital/ohd/commit/1ce4240c3f3cb4ca11e998ed5343f29b41f292f7))
- chore: update collectCoverageFrom patterns in jest.config.js ([6e57fd996](https://github.com/oral-history-digital/ohd/commit/6e57fd99623adda4eea5fd6c5d9909c53f28a258))

### Fixed

- fix: update serializer and explorer pages for correct affiliates display ([#122](https://github.com/oral-history-digital/ohd/pull/122))

## [2.4.1] - 2026-06-09

### Added

- add default affiliate permissions config ([d054e8bae](https://github.com/oral-history-digital/ohd/commit/d054e8bae565157ce8dc9487bc0954dba6d818b9))
- Add OHTM dashboard link in ADG archive ([a5f332274](https://github.com/oral-history-digital/ohd/commit/a5f332274950384383370009831609f143190ddd))

### Fixed

- fix: include collections in catalog search ([#123](https://github.com/oral-history-digital/ohd/pull/123))
- fix: load project data on archive page ([#121](https://github.com/oral-history-digital/ohd/pull/121))
- fix ohd_subjects ([d6dfdf938](https://github.com/oral-history-digital/ohd/commit/d6dfdf93887f36abae04b42a347eeee5d0ee3fff))
- fix findability oai tags ([8b6a85c18](https://github.com/oral-history-digital/ohd/commit/8b6a85c18c3265b0134f03f5690ea7fc99f3949b))
- fix: add HomepageImage to default types for exported UploadedFile blobs ([242009292](https://github.com/oral-history-digital/ohd/commit/242009292024e5ae586067c9b8e30b9ce8db8ab0))
- fix: correct institution export task with calculated project, collection, and interview counts ([ed776b333](https://github.com/oral-history-digital/ohd/commit/ed776b3331617e126334b8ab67e75b8b6e3cb239))
- fix: correctly include name and description in one locale only ([db498fbd5](https://github.com/oral-history-digital/ohd/commit/db498fbd500f9fd91bbd010458b0af2919278572))

## [2.4.0] - 2026-06-05

### Added

- added DOI Registration functionality to archives and collections ([9004f2d](https://github.com/oral-history-digital/ohd/commit/9004f2d8475717e58de460e214de937231158fd2))
- reworked DOI Registration (OAI Datacite XMLs) ([9004f2d](https://github.com/oral-history-digital/ohd/commit/9004f2d8475717e58de460e214de937231158fd2))
- cooperation_partners, funders, leaders and managers as associations on projects (replacing text fields therefore) ([9004f2d](https://github.com/oral-history-digital/ohd/commit/9004f2d8475717e58de460e214de937231158fd2))

### Fixed

- fix(transcript): make timecode validation tape-aware ([#118](https://github.com/oral-history-digital/ohd/pull/118))
- fix(devcontainer): bind ports to localhost for app, db, and solr services ([5b9ae37e2](https://github.com/oral-history-digital/ohd/commit/5b9ae37e22f64ff60c44127b3217406f4bbea1d8))
- fix unify timecode task ([9132ceabc](https://github.com/oral-history-digital/ohd/commit/9132ceabc63f3ff2254629b4517d560892f5f727))
- validate uniqueness of language.code ([05dd83cea](https://github.com/oral-history-digital/ohd/commit/05dd83cea93837dc32fc7728582ccf5c44349355))
- #508 fix updating of registry entries with norm data ([0ea6ec05d](https://github.com/oral-history-digital/ohd/commit/0ea6ec05dd8c9302ef87c6bcc6fb242a597f3fd5))
- fix: make language creation idempotent using find_or_create_by ([6384eedf8](https://github.com/oral-history-digital/ohd/commit/6384eedf8abb570a20d5f8736ff673bf500a9219))
- fix(test): update CSV header handling to use dynamic indices for metadata fields ([379b8bca9](https://github.com/oral-history-digital/ohd/commit/379b8bca92301c8f8449e9589b5a128282943466))
- fix creation of registry entry from norm data api ([266ec536d](https://github.com/oral-history-digital/ohd/commit/266ec536d630b9cfc0f2c63f19d3b09c84cc2250))

## [2.3.5] - 2026-05-20

### Fixed

- fix(users-admin): handle missing project refs in archive management cell ([#116](https://github.com/oral-history-digital/ohd/pull/116))
- fix(forms): validate live field values instead of stale defaults ([#117](https://github.com/oral-history-digital/ohd/pull/117))

## [2.3.4] - 2026-05-19

### Fixed

- fix: extend field size for links in interview metadata ([#113](https://github.com/oral-history-digital/ohd/pull/113))
- fix: improve transcript bookmark performance ([#114](https://github.com/oral-history-digital/ohd/pull/114))

## [2.3.3] - 2026-05-08

### Changed

- set default registry_name_type spelling on registry_entry.create_child ([91b859989](https://github.com/oral-history-digital/ohd/commit/91b859989e96f2e29668ff98f9f8ec0de74d9921))

### Fixed

- fix: quick click redirect on login ([#108](https://github.com/oral-history-digital/ohd/pull/108))
- fix: exclude umbrella projects by default and add include_umbrella option ([#110](https://github.com/oral-history-digital/ohd/pull/110))
- fix: correct mail template texts and add missing translations ([#111](https://github.com/oral-history-digital/ohd/pull/111))
- fix: fetch missing project data on account page ([#112](https://github.com/oral-history-digital/ohd/pull/112))
- fix reindex job ([1b6f8eb13](https://github.com/oral-history-digital/ohd/commit/1b6f8eb132b6a3e08977efda9c821acd5f7b6ee8))
- fix if biographical_entry is empty ([25539216b](https://github.com/oral-history-digital/ohd/commit/25539216bd3b4944df4494bc6714a8d5e89c043a))
- fix empty bios again ([e06d52146](https://github.com/oral-history-digital/ohd/commit/e06d52146284fdb4f5fd0f2ad6a0fb58c00c19f0))
- do not split language codes on - anymore ([e3d0a074d](https://github.com/oral-history-digital/ohd/commit/e3d0a074d7d3c098df73ef0d9c35847567e028ad))
- fix(style): add padding to interview text in mobile and add is-editview-active class ([437cd924d](https://github.com/oral-history-digital/ohd/commit/437cd924dea3635d363bf6b779617b176f4eb164))

### Removed

- chore: remove legacy catalog ([#109](https://github.com/oral-history-digital/ohd/pull/109))

## [2.3.2] - 2026-04-30

### Changed

- feat: improve responsiveness ([#104](https://github.com/oral-history-digital/ohd/pull/104))
- updated Delayed::Worker.max_run_time to 30.minutes ([41fabb778](https://github.com/oral-history-digital/ohd/commit/41fabb7784d16d581530eedf60875f339b03f257))

### Fixed

- 488: Fix interview year facet not restricting other facet values ([#107](https://github.com/oral-history-digital/ohd/pull/107))
- fix: handle media unavailability by resetting player reference ([#105](https://github.com/oral-history-digital/ohd/pull/105))
- fix(search_map): correctly pass workflow types for all parameter ([#106](https://github.com/oral-history-digital/ohd/pull/106))

## [2.3.1] - 2026-04-27

### Changed

- chore: update exported translation strings ([4d4e2dd43](https://github.com/oral-history-digital/ohd/commit/4d4e2dd43d1b57720a9c12d7ff44ac63dc37ff8e))

### Fixed

- fix: update filterInstitutions function to accept an object for parameters and improve usage in InstitutionsList ([b49d3ef46](https://github.com/oral-history-digital/ohd/commit/b49d3ef463e2f31fd1809005723696884d5a4800))
- fix(styles): correct paddings and margins ([577f482a8](https://github.com/oral-history-digital/ohd/commit/577f482a87380adbccc4f76773741a3aae7ecb56))

## [2.3.0] - 2026-04-27

### Added

- 322: Add basic ClamAV virus check for PDF uploads ([#102](https://github.com/oral-history-digital/ohd/pull/102))
- feat: add ClamAV installation to Dockerfile and CI workflow ([2d7b77495](https://github.com/oral-history-digital/ohd/commit/2d7b7749525a073ad054e18b943679252dc56559))
- feat: add export_uploaded_files task to export paths for UploadedFile blobs ([00960bf0f](https://github.com/oral-history-digital/ohd/commit/00960bf0f8e338584744d910453657555a2b7a07))
- feat: redesign homepage, catalog, and project homepages ([#103](https://github.com/oral-history-digital/ohd/pull/103))

### Changed

- reindexing segments as well in reindex job ([e6047614b](https://github.com/oral-history-digital/ohd/commit/e6047614bcb7c6a1a7300beea82922595357adbb))
- Update create_minimal_db.py script ([d05f064ca](https://github.com/oral-history-digital/ohd/commit/d05f064ca66d387f104050d2a56dd7eadc8f1d58))

### Fixed

- fix: hide empty labels and menu items without accessible content ([#99](https://github.com/oral-history-digital/ohd/pull/99))
- fix: slow select all and metadata export URL overflow ([#100](https://github.com/oral-history-digital/ohd/pull/100))
- fix: prevent registration form submission without result ([#101](https://github.com/oral-history-digital/ohd/pull/101))
- fix: improve ownership handling for volume mount points in entrypoint script ([68cdb992e](https://github.com/oral-history-digital/ohd/commit/68cdb992e111488e72ab821b5a248eecec98b7e9))

### Removed

- chore: remove legacy cedis_archive plugin (unused) ([#98](https://github.com/oral-history-digital/ohd/pull/98))

## [2.2.1] - 2026-04-09

### Fixed

- fix: enhance user authorization checks for instance settings in UsersAdminTabPanel ([6b4a43b54](https://github.com/oral-history-digital/ohd/commit/6b4a43b5406469fbe1518b59b9a578eeb35abefc))

### Changed

- chore: update default branch to 'staging' in deployment configuration ([1c957f7dc](https://github.com/oral-history-digital/ohd/commit/1c957f7dcc26a41427cb8f128514f5bc0cfe2c12))

## [2.2.0] - 2026-04-09

### Added

- feat: segment inline edit ([#85](https://github.com/oral-history-digital/ohd/pull/85))
- feat: add homepage settings endpoints and admin page ([#95](https://github.com/oral-history-digital/ohd/pull/95))
- feat: implement Hot Module Replacement (HMR) with React Fast Refresh support ([#81](https://github.com/oral-history-digital/ohd/pull/81))

### Changed

- feat: improve styles in search page ([#96](https://github.com/oral-history-digital/ohd/pull/96))
- cleanup citation ([4354e960e](https://github.com/oral-history-digital/ohd/commit/4354e960e46337c60b66198e959c75267f680acd))

### Fixed

- fix: redirect errors on registration and login ([#94](https://github.com/oral-history-digital/ohd/pull/94))
- redirect after otp sign in ([4e6649e01](https://github.com/oral-history-digital/ohd/commit/4e6649e0132fe5af29ab3209d6e9f1708f567b0f))
- add redirection after passkey sign in ([c0d45c33c](https://github.com/oral-history-digital/ohd/commit/c0d45c33cd19b2be2196637cefb71f14923b9efb))
- fix: redirect errors on registration and login (#94) ([593b03e35](https://github.com/oral-history-digital/ohd/commit/593b03e359f4dcc5e70e34e3665760bf264a44ea))
- prevent uploads with non-ms timecodes (transcript/ER) ([ce415858b](https://github.com/oral-history-digital/ohd/commit/ce415858b2a9ad4594c3a304470c6e827f5438c9))
- adapt tests to restricted timecode format ([fff6c9cc6](https://github.com/oral-history-digital/ohd/commit/fff6c9cc69e5d0f0296b2d2d192fede1ec930f55))

## [2.1.0] - 2026-03-23

### Added

- feat: add task for translation export/import ([#89](https://github.com/oral-history-digital/ohd/pull/89))
- feat(user): refactor registration to hooks and add register page route ([#91](https://github.com/oral-history-digital/ohd/pull/91))
- adding segments task to update timecodes ([4bf2217c2](https://github.com/oral-history-digital/ohd/commit/4bf2217c23140726f1d3a0330a56305cf1e0ec9b))
- extend rake task to unify timecodes ([abbf1d3ba](https://github.com/oral-history-digital/ohd/commit/abbf1d3ba368a7abd6bf094c29bde74c5b856608))
- feat(ci): add production build step to jest test runs ([2b573e284](https://github.com/oral-history-digital/ohd/commit/2b573e284bfa7c6c72191a141065314b9cc91e4b))

### Changed

- change timecodes to unique ms format ([a20d80b7b](https://github.com/oral-history-digital/ohd/commit/a20d80b7b61c7364d0018db26a55d0ead0bfe313))
- adapt to decimal time format ([f9b4155d6](https://github.com/oral-history-digital/ohd/commit/f9b4155d6cffa29b430336df7a3ea5e7bd18e5bd))
- rm test cae from segments task ([35c8aeeb1](https://github.com/oral-history-digital/ohd/commit/35c8aeeb1566c19cfd117ec298cb31c8f5e2275a))
- serialize blank lat/lon values to null ([e55cf92b3](https://github.com/oral-history-digital/ohd/commit/e55cf92b30975182460bf6912042461702164424))

### Fixed

- fix: minor corrections ([#90](https://github.com/oral-history-digital/ohd/pull/90))
- fix: avoid cache leaks across visibility contexts (anonymous/admin/per-user) ([#86](https://github.com/oral-history-digital/ohd/pull/86))
- fix: add project count updates for institutions on project changes ([#87](https://github.com/oral-history-digital/ohd/pull/87))
- fix: implement formatDuration utility to fix duration.split is not a function errors ([#92](https://github.com/oral-history-digital/ohd/pull/92))
- fix: enhance timecode parsing to support colon-separated sub-seconds and frames ([#84](https://github.com/oral-history-digital/ohd/pull/84))
- rm doubled ohd conditions ([5c7247940](https://github.com/oral-history-digital/ohd/commit/5c7247940440c7a3e382331d478e76a5eed0c03c))

## [2.0.0] - 2026-03-12

### Added

- feat: add Multifactor Authentication
- feat: add devises lockable (locked after five authentication trials)

## [1.9.1] - 2026-02-26

### Added

- feat: add Docker base image ([#78](https://github.com/oral-history-digital/ohd/pull/78))

### Changed

- refactor: change file structure of startpage module ([#75](https://github.com/oral-history-digital/ohd/pull/75))
- refactor: use shared base image in devcontainer, downgrade to Solr 5.5, simplify setup ([#80](https://github.com/oral-history-digital/ohd/pull/80))

### Fixed

- fix: prevent orphaned contributions when deleting a ContributionType ([#77](https://github.com/oral-history-digital/ohd/pull/77))
- fix: correct issues with metadata fields ([#76](https://github.com/oral-history-digital/ohd/pull/76))
- fix: prevent description/observations being overwritten with plain string in InterviewUpdateSerializer ([#79](https://github.com/oral-history-digital/ohd/pull/79))
- rm project based cache for translation values ([7a13a9854](https://github.com/oral-history-digital/ohd/commit/7a13a985475b93b02c3197593fbc779fad82c604))
- rm project based cache on single translation values ([6c3242e8a](https://github.com/oral-history-digital/ohd/commit/6c3242e8a21c2dda983bca46448a8f61dd33c6e7))
- prevent RegistryNameForm from closing on a searched registry entry ([98e7bdea0](https://github.com/oral-history-digital/ohd/commit/98e7bdea0ae403fd61aec3f574e071da1961a717))
- verify norm_data being destroyed on registry_entry.destroy ([bdca4df92](https://github.com/oral-history-digital/ohd/commit/bdca4df928a4300b03f1a26f93760b0e8c6261c3))

## [1.9.0] - 2026-02-17

### Added

- feat: add generic button component ([#70](https://github.com/oral-history-digital/ohd/pull/70))
- feat: add InlineNotification component ([#71](https://github.com/oral-history-digital/ohd/pull/71))
- feat: improve UI feedback ([#72](https://github.com/oral-history-digital/ohd/pull/72))
- adding tamil font to transcript pdf ([7705babcf](https://github.com/oral-history-digital/ohd/commit/7705babcf4908cbf4c2aefeac7ccf73f703d4fc3))
- install texlive-lang-other and texlive-lang-arabic on github ci ([1f3e82c27](https://github.com/oral-history-digital/ohd/commit/1f3e82c27f1804478e11038e612103adda4bbc7a))
- translation_value search helper method ([2e40afd7b](https://github.com/oral-history-digital/ohd/commit/2e40afd7b4213d5ee1177bf5caf236c727e792c5))
- show post landing page data in tei as well ([b4db86a19](https://github.com/oral-history-digital/ohd/commit/b4db86a196be27a960f94443bd053c61ec30ff41))
- add public bio to tei ([713413d95](https://github.com/oral-history-digital/ohd/commit/713413d95b6aca87150f5e8e9ecf2117c2cbaf94))
- extending registry export with other normdata-providers (1) #419 ([8e26b3f4f](https://github.com/oral-history-digital/ohd/commit/8e26b3f4f252d48c1c8e3731efec43e8048970c8))
- tei: add headings #453 ([c57e7e6c1](https://github.com/oral-history-digital/ohd/commit/c57e7e6c189dc069660edb614293f00b22ae3330))

### Changed

- refactor: restructure forms component and remove Redux container pattern ([#68](https://github.com/oral-history-digital/ohd/pull/68))
- refactor: centralize form state and simplify nested form routing ([#69](https://github.com/oral-history-digital/ohd/pull/69))
- slightly refactor pdf transcript ([8f86696d7](https://github.com/oral-history-digital/ohd/commit/8f86696d7eb7c8ffe21bf7e7558f02a80948d84c))
- speaker in pdf transcript only on speaker change ([5ba681cc5](https://github.com/oral-history-digital/ohd/commit/5ba681cc534825095d820fde8c1939c114d09aca))
- show landing page for restricted interviews again ([b72cb0e8b](https://github.com/oral-history-digital/ohd/commit/b72cb0e8b0cd9cc9cc1b5b0a02a43731fac07a57))
- make anonymisation parsing in segments non-greedy ([a0f1160f8](https://github.com/oral-history-digital/ohd/commit/a0f1160f8a69c9eebe680b5a13424c5498d0ffaf))
- non-greedy anonymisation for public version as well ([194425839](https://github.com/oral-history-digital/ohd/commit/194425839fd32898ece91d105e41b8da5a4c13ec))
- tei: observations only if public #445 ([e58ed528e](https://github.com/oral-history-digital/ohd/commit/e58ed528ea0e6195363957869156d8ed635bc0d6))
- display fullnames if configured in tei #444 ([7c4e7a3c2](https://github.com/oral-history-digital/ohd/commit/7c4e7a3c26f6f5aed56b5968212148ddf095eb49))
- unify contribution_type translations in transcript PDF #371 ([1aec79f49](https://github.com/oral-history-digital/ohd/commit/1aec79f49904ce3e5600758bcfe5e643aa71292f))
- no still for restricted interviews preview #378 ([1083470d2](https://github.com/oral-history-digital/ohd/commit/1083470d2feb0100dce7dce08535e8b52db2f2d9))
- rename tei link ([91f0c91ce](https://github.com/oral-history-digital/ohd/commit/91f0c91ce7801fbca1647636840bbbe4d0d2ee7d))
- reading factgrid normdata on registry_entry import as well #419 ([c29fee526](https://github.com/oral-history-digital/ohd/commit/c29fee526d46cba9f53573586d2a3eadcb0ae94a))
- no preview img for restricted interviews #146 ([83d0916e7](https://github.com/oral-history-digital/ohd/commit/83d0916e73560de111d687ecffc2e859b5882b55))
- no preview for unshared interviews #146 ([b4b13f985](https://github.com/oral-history-digital/ohd/commit/b4b13f985c7562499c9bcc962ee9310ea3cbfca3))

### Fixed

- fix: update media missing text handling and display ([#73](https://github.com/oral-history-digital/ohd/pull/73))
- 370: Fix missing translations when redirecting to default locale ([#74](https://github.com/oral-history-digital/ohd/pull/74))
- flush rtl languages right #324, use xelatex and it s standart packages ([e235f69d1](https://github.com/oral-history-digital/ohd/commit/e235f69d15ac42be2a3f5d0e27a36e12146db767))
- prevent empty segments to crash pdf ([9c8c4020b](https://github.com/oral-history-digital/ohd/commit/9c8c4020bc0a023e707159f06f2951e874647225))
- destroy tapes and segments after verifying basic correctness of uploaded edit-table ([a4a5d4e4f](https://github.com/oral-history-digital/ohd/commit/a4a5d4e4f63c4bc15372c32d66ffc6ce679ecb2d))
- fix et-import ([921553af7](https://github.com/oral-history-digital/ohd/commit/921553af7a68bf4074f17d179592a689864dd0f5))
- tei fixes ([6d3693a37](https://github.com/oral-history-digital/ohd/commit/6d3693a3782bf4b98f9ca320e0747111ade7cb7e))
- tei fixes ([87ec738ff](https://github.com/oral-history-digital/ohd/commit/87ec738ffb571c75d7a99b609d8703127380ce1c))
- do not validate language.code ([efb614cb2](https://github.com/oral-history-digital/ohd/commit/efb614cb24249f1d6389b4220e4926febe0f1e0b))

## [1.8.0] - 2026-01-22

### Added

- feat: add DOMPurify-based sanitization to prevent XSS Attacks ([#67](https://github.com/oral-history-digital/ohd/pull/67))
- feat: add generic button component ([#70](https://github.com/oral-history-digital/ohd/pull/70))
- feat: add InlineNotification component ([#71](https://github.com/oral-history-digital/ohd/pull/71))
- chore: add jsconfig.json for IDE configuration ([b44b11b87](https://github.com/oral-history-digital/ohd/commit/b44b11b87bdc8cb758647b5af8cbfeb0ab86e300))
- adding workflow_state to collections #368 ([944c2521e](https://github.com/oral-history-digital/ohd/commit/944c2521e645b7643ec01035b29ec962fe8f8a22))
- feat: add archive stats task and refactor for consistency ([3746f17f0](https://github.com/oral-history-digital/ohd/commit/3746f17f02df7f114e2fb06e155406418764b8c0))
- add publication_date to project-serializer #443 ([0702214fe](https://github.com/oral-history-digital/ohd/commit/0702214fe8993950cfa728a0843aae8f54e615cd))
- sanitize access mail #427 ([b7be55148](https://github.com/oral-history-digital/ohd/commit/b7be55148feb594e5f465504a4fe615726359eb8))
- sanitize html in serializers #427 ([17c9d8b94](https://github.com/oral-history-digital/ohd/commit/17c9d8b94fda819fbda62a80f6bb468d4f6079b8))
- prevent sql-injection in users_controller #427 ([fca75390d](https://github.com/oral-history-digital/ohd/commit/fca75390d49e92c362b7ff92d28f832b168e2eea))
- oai: adding lang to funder and creator tags ([ffed8ab78](https://github.com/oral-history-digital/ohd/commit/ffed8ab78f200fa25eb3ffaa5bc74bc59568e1cc))
- add test to ensure nested scope functionality ([918c03037](https://github.com/oral-history-digital/ohd/commit/918c0303755c4a130f95cddc8a8defed7d3a4d69))
- extend csv-transcript upload test ([1949736e0](https://github.com/oral-history-digital/ohd/commit/1949736e0b5904e3922f4a5b9fe596c3894d60a1))

### Fixed

- cleanup unused helper ([a65c14945](https://github.com/oral-history-digital/ohd/commit/a65c14945b560af686afda361748f57c447bc88c))
- prevent sql injection in task_type #427 ([f129d23d8](https://github.com/oral-history-digital/ohd/commit/f129d23d8a1296ac5030a69ac21a2c3e8a289533))
- fix: adjust styling for mog startpage video ([bd96d29cc](https://github.com/oral-history-digital/ohd/commit/bd96d29cc9f6f72225f3e351610e7fee0582754d))
- fix sanitizing in application serializer ([efa9d0871](https://github.com/oral-history-digital/ohd/commit/efa9d0871e3319c02a21211920c007e36672fc7f))
- fix OHD fulltext search ([2c808aee4](https://github.com/oral-history-digital/ohd/commit/2c808aee440e75ef4b529a1818f638b3eeba6eb0))
- setNames in english #353 ([60285956f](https://github.com/oral-history-digital/ohd/commit/60285956f938b9752a7b547351825e7533b00f73))
- shared interviews count in oai collections and archives #345 ([a62f38539](https://github.com/oral-history-digital/ohd/commit/a62f385394999ff077203e9068cb154efc0882cc))
- basically reverting fcfe87da4d5f503d1297704974c59b5619eca901, readding index into various forms which are used as nested forms, thus re-asuring functionality ([31bf3288e](https://github.com/oral-history-digital/ohd/commit/31bf3288e5372769bf2b9708e7af1832c7cebd74))
- #146 landing page only for public interviews ([e6c8ed410](https://github.com/oral-history-digital/ohd/commit/e6c8ed410195e3fab868dc40bd27aa32ac0e5374))
- pre-login registry description #319 ([745fc0437](https://github.com/oral-history-digital/ohd/commit/745fc0437f775a540b60e069c18e0ec8abe43d32))
- #3215 adjust registry-references count to restricted interviews ([98563dcd4](https://github.com/oral-history-digital/ohd/commit/98563dcd4e3e401addd48ba5b5b09ed838fc1efb))
- #421 do not translate nil lat/long values to nil, dedalo defaults seem to be already deleted ([d95e6bfc8](https://github.com/oral-history-digital/ohd/commit/d95e6bfc8d06a2c9676d936bc834fdfd3e5efdff))
- fix: add defensive checks in ProjectLogo component ([d30fa25c5](https://github.com/oral-history-digital/ohd/commit/d30fa25c5994762ae933f5374482ce167bc35076))
- #430 fix registry-reference display ([e43be8269](https://github.com/oral-history-digital/ohd/commit/e43be82697f005443dcfcb3cbf313a3cd39e5731))
- fix: update schema version and modify table definitions for consistency ([d3ca97b54](https://github.com/oral-history-digital/ohd/commit/d3ca97b5480d369ddf9bd245fe8d55cc432330d8))
- issues|374 ([26b92c168](https://github.com/oral-history-digital/ohd/commit/26b92c168fa9378e8fc6b74cad42053d4e74c0f5))
- issues|373 ([e61381213](https://github.com/oral-history-digital/ohd/commit/e61381213e48f3037916050fef894807edeb92bc))

## [1.7.0] - 2026-01-22

### Added

- Implement interview year facet ([#66](https://github.com/oral-history-digital/ohd/pull/66))
- adding tei to complete export ([8977a5377](https://github.com/oral-history-digital/ohd/commit/8977a5377ef53b5f2f23904c2d8967a646ecd74e))

### Changed

- chore: update schema.rb to include latest migrations ([c16e953d6](https://github.com/oral-history-digital/ohd/commit/c16e953d6f1ddbdaf5bf4f7cc3b7e219545975be))
- slight performance improvement on registry_entry_serializer ([633a96909](https://github.com/oral-history-digital/ohd/commit/633a96909d7809e8e791af63da49967cb6412190))
- adding += to password regex on frontend ([6ab0fc4e2](https://github.com/oral-history-digital/ohd/commit/6ab0fc4e2344fe386ada6785bc675081ffc589a5))
- configure delayed job to use more workers and less time per job ([ba3b0ea39](https://github.com/oral-history-digital/ohd/commit/ba3b0ea39724d54564092932850ba638a40d5cef))

### Fixed

- fix: correct display of StartPageVideo ([#64](https://github.com/oral-history-digital/ohd/pull/64))
- fix: 'mday out of range' error in transcript PDF generation ([#65](https://github.com/oral-history-digital/ohd/pull/65))
- fix photo upload ([e11418330](https://github.com/oral-history-digital/ohd/commit/e11418330ce2a8c7b430190482d6e27e3792fc9b) & [e083a40f3](https://github.com/oral-history-digital/ohd/commit/e083a40f3ab82ba9b47f67257e85abbf4c707398))
- hide fulltext-search-field and disable fulltext-search unless logged in and permitted or project configured to show it ([e2ecceb4b](https://github.com/oral-history-digital/ohd/commit/e2ecceb4b13c93667bb76e09196d3601240f7352))
- fix search for logged in users ([12baffcfc](https://github.com/oral-history-digital/ohd/commit/12baffcfccb6ee8ad054247d73da89995b0cdaf2))
- fix browser-back-button problem on editing projects ([a1db63468](https://github.com/oral-history-digital/ohd/commit/a1db6346836af4dabf4a7305ee95bedc4488635b))
- fix: use precompiled platform-specific gems in devcontainer ([6b9eaadfb](https://github.com/oral-history-digital/ohd/commit/6b9eaadfb762a30600a55dca4b4e36eb123df052))
- safe normdata links wo provider ([14d1d7432](https://github.com/oral-history-digital/ohd/commit/14d1d7432d94d38a5f1f30421cbf797784777c4d))
- fix: update Spinner component to handle invalid size prop and improve propTypes definition ([677b921c4](https://github.com/oral-history-digital/ohd/commit/677b921c4dd63a20fc03559155748281b5679dcb))
- fix: add pending migrations step to devcontainer setup script ([0c5a9b5cd](https://github.com/oral-history-digital/ohd/commit/0c5a9b5cd7547fd8e933367e5bc55cf757308f5a))

## [1.6.0] - 2026-01-09

### Added

- adding TEI download link ([eaec8e043](https://github.com/oral-history-digital/ohd/commit/eaec8e04305a6065d1d538fb735c9996b255fd62))

### Changed

- perf: replace with .pluck() for database queries ([#59](https://github.com/oral-history-digital/ohd/pull/59))
- perf: optimize current_project method with caching and memoization ([#60](https://github.com/oral-history-digital/ohd/pull/60))

### Fixed

- fix: correctly save interview metadata observations ([#61](https://github.com/oral-history-digital/ohd/pull/61))
- fix: only show subtitle options for languages with transcript in media player ([#62](https://github.com/oral-history-digital/ohd/pull/62))
- adding ohd-project to the initially loaded projects, creating ohd-registry-references needs it ([8fe64de5d](https://github.com/oral-history-digital/ohd/commit/8fe64de5d089f13f2e8553661488900df1fb43de))
- overwrite registrations_controller to integrate logging on registration-errors ([cb103763e](https://github.com/oral-history-digital/ohd/commit/cb103763ee2db40a274c97ddd81d9a521d0534f5))
- fixing oai ([30d68cb79](https://github.com/oral-history-digital/ohd/commit/30d68cb79df74bb5d82b6c9e2ec52f557a9531e7))
- some oai fixes ([505cfc614](https://github.com/oral-history-digital/ohd/commit/505cfc6148d7e2bcd4e73fe6f1444990c8830c2e))
- oai: url-identifier in default locale ([696952ae9](https://github.com/oral-history-digital/ohd/commit/696952ae9c0822ec83233941a6b8fcf3679895b7))
- fix complete export ([6c037a5b7](https://github.com/oral-history-digital/ohd/commit/6c037a5b75d7c6b0a87dac45cf4574fad6effd99), ([dd94b6b3b](https://github.com/oral-history-digital/ohd/commit/dd94b6b3b7fd0dff8cff5bd1f1b98d572620fe6c))

### Removed

- chore: remove obsolete spec files and config ([#63](https://github.com/oral-history-digital/ohd/pull/63))

## [1.5.0] - 2025-12-16

### Added

- feat: add admin tasks ([#57](https://github.com/oral-history-digital/ohd/pull/57))

### Changed

- perf: selectively load necessary projects only ([#56](https://github.com/oral-history-digital/ohd/pull/56))
- INTARCH-3260: Remove language from sort options ([#58](https://github.com/oral-history-digital/ohd/pull/58))

### Fixed

- prevent multiplied lines in registry-entry csv export ([d1b905390](https://github.com/oral-history-digital/ohd/commit/d1b905390e8fa31bcf1d323f13ea713c6ac50881))
- force utf8 in read_bulk_texts_file_job ([839efca21](https://github.com/oral-history-digital/ohd/commit/839efca215785ff3cf8b5e95ed3bcd67d9586da2))
- fix file deletion after read_bulk_texts_file_job ([158e9bed1](https://github.com/oral-history-digital/ohd/commit/158e9bed1d93ff396405db30dde95849386fc59f))
- oai: wish fulfillment ([210446f67](https://github.com/oral-history-digital/ohd/commit/210446f674a55b5e71d5f259ba07f91ef8f70f18))
- oai: project and collection subject-registry-entries ([d4696c63b](https://github.com/oral-history-digital/ohd/commit/d4696c63b15de6bc7ed80dd8653181df6c2e4924))
- show all registry-references always ([b46e59e1b](https://github.com/oral-history-digital/ohd/commit/b46e59e1b6c901c0700b069212bb8dd41b112b24))

## [1.4.4] - 2025-12-05

### Fixed

- fix: update tabIndex initialization to prevent unnecessary API calls ([#54](https://github.com/oral-history-digital/ohd/pull/54))

## [1.4.3] - 2025-12-04

### Changed

- feat: add pre-commit hook for formatting with prettier ([#53](https://github.com/oral-history-digital/ohd/pull/53))

## [1.4.2] - 2025-12-04

### Fixed

- fix deletion of users ([04c4c0055](https://github.com/oral-history-digital/ohd/commit/04c4c00553b8171988cf6a9830b79319a05351dd))
- fix removing users ([d02f15668](https://github.com/oral-history-digital/ohd/commit/d02f1566811fdfff6234e91eb9634480ccc33f3d))
- load translations in UserForm to respond correctly to user ([f0c2621b9](https://github.com/oral-history-digital/ohd/commit/f0c2621b9c3af43a58435c7a0518f408f542e6f2))

### Changed

- extend password regex ([b80ab0cd5](https://github.com/oral-history-digital/ohd/commit/b80ab0cd51454e1aca5209e426d421ba9b183944))
- adding thunk to userform-test ([b00ca1571](https://github.com/oral-history-digital/ohd/commit/b00ca15718b9afa4b137b961c0dc97808763bb3f))
- mv getting translation_values for locale method to model, include translations in policy ([da29d0665](https://github.com/oral-history-digital/ohd/commit/da29d06657d2f1fed5351e31b8923890f199f5ea))
- oai: rm whitespace ([86320fc87](https://github.com/oral-history-digital/ohd/commit/86320fc8756e7713785293592ea59cbd046fd9bb))
- OOH-89: Add translations for Doorkeeper OpenID Connect ([5c3aa8dc3](https://github.com/oral-history-digital/ohd/commit/5c3aa8dc3e4c0862b358b423ebdbfd328129a720))

## [1.4.1] - 2025-11-28

### Added

- feat: Improve loading UX ([#44](https://github.com/oral-history-digital/ohd/pull/44))
- feat: Add interview id to possible default search orders ([#50](https://github.com/oral-history-digital/ohd/pull/50))
- feat: Hide catalog labels ([#49](https://github.com/oral-history-digital/ohd/pull/49))

### Fixed

- fix: Tape changes ([#48](https://github.com/oral-history-digital/ohd/pull/48))
- fix: Catalog links ([#52](https://github.com/oral-history-digital/ohd/pull/52))
- fix: Click on search results ([#51](https://github.com/oral-history-digital/ohd/pull/51))

## [1.4.0] - 2025-11-20

### Added

- feat: make media player responsive ([#43](https://github.com/oral-history-digital/ohd/pull/43))
- more restrictive password validation ([877839a](https://github.com/oral-history-digital/ohd/commit/877839a1c36b9d54e5a9e59781b4a8e6d90918fd))

### Changed

- oai: no description on sets ([06a04a5](https://github.com/oral-history-digital/ohd/commit/06a04a54d3fc0ca8447c6c7aea473ccf8f5ccfc4))
- oai: exclude unshared interviews ([1d54b61](https://github.com/oral-history-digital/ohd/commit/1d54b6101a8e797f36fb9a542da2e62a8e112272))
- oai collections project.leader instead of project.manager in field DataManager ([5547c6b](https://github.com/oral-history-digital/ohd/commit/5547c6b65eb7fcbb48d9357255ca9fef04ecf8a0))
- oai: display only existing media formats ([dd526ce](https://github.com/oral-history-digital/ohd/commit/dd526ce3834c9fae2fbfed974e0e9bc0235f33c9))
- disable changing of names in user account ([29ec37c](https://github.com/oral-history-digital/ohd/commit/29ec37c48cb18c5323c5fda48a3e77545dfb38e0))

### Fixed

- fix: ignore parentetheses in initials calculation ([#45](https://github.com/oral-history-digital/ohd/pull/45))
- fix: handle empty values in facets ([#46](https://github.com/oral-history-digital/ohd/pull/46))

## [1.3.0] - 2025-11-17

### Changed

- feat: improve people loading for performance improvement ([#37](https://github.com/oral-history-digital/ohd/pull/37))

## [1.2.1] - 2025-11-12

### Added

- contribution types are configurable to be shown on landing page ([e2e511c](https://github.com/oral-history-digital/ohd/commit/e2e511c10b3fbb26083dbcf38c4a3c679c31ccad))

## [1.2.0] - 2025-11-10

### Added

- feat: change initials logic ([#40](https://github.com/oral-history-digital/ohd/pull/40))
- feat: selectively load locales ([#38](https://github.com/oral-history-digital/ohd/pull/38))

### Fixed

- fix: remove collections from translations loading for selective fetching ([f9a281a](https://github.com/oral-history-digital/ohd/commit/ca3c45194d769cc9b335ccf1a3c0266269ca89c4))

## [1.1.13] - 2025-11-06

### Added

- Add link to archive catalog page from archive facets in OHD search

### Fixed

- Fix number of interviews on welcome page
- Fix number of interviews in the catalog

## [1.1.12] - 2025-10-29

### Added

- Improved visibility and styling for 'view search snippets' button in search result cards ([#41](https://github.com/oral-history-digital/ohd/pull/41))

### Fixed

- Single sign on for MMT redirect did not work on first try
- Search result snippets did not display transcription characters correctly

## [1.1.11] - 2025-10-28

### Fixed

- fix: updating status on transcript (public/unshared)
- tests for transcript status update

## [1.1.10] - 2025-10-27

### Added

- statistics table for norm data api

## [1.1.9] - 2025-10-17

- fix: frontend tests ([#31](https://github.com/oral-history-digital/ohd/pull/31))

## [1.1.8] - 2025-10-09

### Fixed

- improve nested transcription tags ([3a80cc3](https://github.com/oral-history-digital/ohd/commit/3a80cc33f099ca140962eb6e2704759bb5dfceb7))
- fix: improve favicon management ([#29](https://github.com/oral-history-digital/ohd/pull/32))
- fix: backend tests ([#30](https://github.com/oral-history-digital/ohd/pull/30))

## [1.1.7] - 2025-09-29

### Fixed

- fix: favicon cache busting ([#29](https://github.com/oral-history-digital/ohd/pull/29))
- Revert pull request [#23](https://github.com/oral-history-digital/ohd/pull/23) ([7bd8b62](https://github.com/oral-history-digital/ohd/commit/7bd8b62d69a319219389d8a3df3de094cd394d5a))
- hide 'add registry entry child' button for non-permitted users ([3d04341](https://github.com/oral-history-digital/ohd/commit/3d043413692cdfbb6bd129977edae4124b2bf545))
- adding default metadatafield for secondary_translation_language ([5c8fc60](https://github.com/oral-history-digital/ohd/commit/5c8fc60f07372af912b2a0edb5d8c834414f4e2b))
- export photos with empty caption as well ([e930d1f](https://github.com/oral-history-digital/ohd/commit/e930d1f062c271517f6154bd944d111d7a8bdc20))
- fixing some tests ([8d81826](https://github.com/oral-history-digital/ohd/commit/8d818269513dd1016c2f8bdf90162ec04ae0fc3c))
- rename translation-key to interview_id to not confuse with 'indonesian' ([2b61a99](https://github.com/oral-history-digital/ohd/commit/2b61a99c9a1ef09b31353cfb3f3e41da67d2691a))
- comment un-working validation on normdata-id ([76b36a5](https://github.com/oral-history-digital/ohd/commit/76b36a57269b1120dc60cafb5b46b02d44a4c4be))
- do not create MediaStream permissions per default any more ([e79b2b5](https://github.com/oral-history-digital/ohd/commit/e79b2b5d6376b488eb0e98c0ee41edc2076f7db5))

## [1.1.6] - 2025-09-23

### Added

- adding possibility to remove transcript by language ([6dfc0a7](https://github.com/oral-history-digital/ohd/commit/6dfc0a7893787caef470aa9399e84b6d11b4ea4e))

## [1.1.5] - 2025-09-19

### Added

- INTARCH-3193: Show oh.d version in site footer.

### Fixed

- fix: get frontend tests running ([#23](https://github.com/oral-history-digital/ohd/pull/23))
- INTARCH-3191: Fix materials caching bug ([d315ea1](https://github.com/oral-history-digital/ohd/commit/d315ea17274b5438b1915c410461fcadd957fb28))

### Changed

- updating url for DOI submission ([90bc418](https://github.com/oral-history-digital/ohd/commit/90bc41851d399a2ae759edc62dee03b77d2647e4))
- use alpha3 translations in MarkTextForm ([217460c](https://github.com/oral-history-digital/ohd/commit/217460ce28d6588260ff5a27fa93a3632790f87e))

## [1.1.4] - 2025-09-17

### Added

- Add materials to role and permission rake tasks ([#24](https://github.com/oral-history-digital/ohd/pull/24))

## [1.1.3] - 2025-09-15

### Fixed

- fix: correctly apply RTL display of segments (INTARCH-3132) ([#22](https://github.com/oral-history-digital/ohd/pull/22))

## [1.1.2] - 2025-09-10

### Added

- improvements to tei-header ([see changelog](https://github.com/oral-history-digital/ohd/compare/v1.1.1...v1.1.2))

## [1.1.1] - 2025-09-09

### Added

- new-registration-info mail in project.default_locale ([32087d4](https://github.com/oral-history-digital/ohd/commit/32087d44229eb735aac97d478e6beff8ea6a7aad))
- add landing_page-registry_references to interview-base-serializer ([a22aad4](https://github.com/oral-history-digital/ohd/commit/a22aad40de6ea9c90e351d515cfeaab573af13a6))
- add order_priority-input to registry_name-form ([76a624a](https://github.com/oral-history-digital/ohd/commit/76a624ac645068c3eb78c4cf15d625f7cdaee21e))

## [1.1.0] - 2025-09-04

### Added

- feat: Implement pdf materials for interviews ([#21](https://github.com/oral-history-digital/ohd/pull/21))

## [1.0.1] - 2025-09-03

### Fixed

- fix: correctly display all available UI languages in video player ([#19](https://github.com/oral-history-digital/ohd/pull/19))

## [1.0.0] - 2025-09-03

Initial numbered public release of Oral History.Digital. The project has been developed for several years. This release starts documenting the progress using semantic versioning. Main architecture at this point:

- Rails backend with REST API and admin UI
- React frontend bundled into the Rails app
- Dev container (VS Code) with Solr and MariaDB for easy local development
- Capistrano deploy recipes for staging and production; feature-branch staging deploys supported
- Test suite and CI-ready structure (Rails tests, Jest for frontend)

[2.14.2]: https://github.com/oral-history-digital/ohd/compare/v2.14.1...v2.14.2
[2.14.1]: https://github.com/oral-history-digital/ohd/compare/v2.14.0...v2.14.1
[2.14.0]: https://github.com/oral-history-digital/ohd/compare/v2.13.3...v2.14.0
[2.13.3]: https://github.com/oral-history-digital/ohd/compare/v2.13.2...v2.13.3
[2.13.2]: https://github.com/oral-history-digital/ohd/compare/v2.13.1...v2.13.2
[2.13.1]: https://github.com/oral-history-digital/ohd/compare/v2.13.0...v2.13.1
[2.13.0]: https://github.com/oral-history-digital/ohd/compare/v2.12.0...v2.13.0
[2.12.0]: https://github.com/oral-history-digital/ohd/compare/v2.11.2...v2.12.0
[2.11.2]: https://github.com/oral-history-digital/ohd/compare/v2.11.1...v2.11.2
[2.11.1]: https://github.com/oral-history-digital/ohd/compare/v2.11.0...v2.11.1
[2.11.0]: https://github.com/oral-history-digital/ohd/compare/v2.10.1...v2.11.0
[2.10.1]: https://github.com/oral-history-digital/ohd/compare/v2.10.0...v2.10.1
[2.10.0]: https://github.com/oral-history-digital/ohd/compare/v2.9.1...v2.10.0
[2.9.1]: https://github.com/oral-history-digital/ohd/compare/v2.9.0...v2.9.1
[2.9.0]: https://github.com/oral-history-digital/ohd/compare/v2.8.0...v2.9.0
[2.8.0]: https://github.com/oral-history-digital/ohd/compare/v2.7.2...v2.8.0
[2.7.2]: https://github.com/oral-history-digital/ohd/compare/v2.7.1...v2.7.2
[2.7.1]: https://github.com/oral-history-digital/ohd/compare/v2.7.0...v2.7.1
[2.7.0]: https://github.com/oral-history-digital/ohd/compare/v2.6.4...v2.7.0
[2.6.4]: https://github.com/oral-history-digital/ohd/compare/v2.6.3...v2.6.4
[2.6.3]: https://github.com/oral-history-digital/ohd/compare/v2.6.2...v2.6.3
[2.6.2]: https://github.com/oral-history-digital/ohd/compare/v2.6.1...v2.6.2
[2.6.1]: https://github.com/oral-history-digital/ohd/compare/v2.6.0...v2.6.1
[2.6.0]: https://github.com/oral-history-digital/ohd/compare/v2.5.0...v2.6.0
[2.5.0]: https://github.com/oral-history-digital/ohd/compare/v2.4.2...v2.5.0
[2.4.2]: https://github.com/oral-history-digital/ohd/compare/v2.4.1...v2.4.2
[2.4.1]: https://github.com/oral-history-digital/ohd/compare/v2.4.0...v2.4.1
[2.4.0]: https://github.com/oral-history-digital/ohd/compare/v2.3.5...v2.4.0
[2.3.5]: https://github.com/oral-history-digital/ohd/compare/v2.3.4...v2.3.5
[2.3.4]: https://github.com/oral-history-digital/ohd/compare/v2.3.3...v2.3.4
[2.3.3]: https://github.com/oral-history-digital/ohd/compare/v2.3.2...v2.3.3
[2.3.2]: https://github.com/oral-history-digital/ohd/compare/v2.3.1...v2.3.2
[2.3.1]: https://github.com/oral-history-digital/ohd/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/oral-history-digital/ohd/compare/v2.2.1...v2.3.0
[2.2.1]: https://github.com/oral-history-digital/ohd/compare/v2.2.0...v2.2.1
[2.2.0]: https://github.com/oral-history-digital/ohd/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/oral-history-digital/ohd/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/oral-history-digital/ohd/compare/v1.9.1...v2.0.0
[1.9.1]: https://github.com/oral-history-digital/ohd/compare/v1.9.0...v1.9.1
[1.9.0]: https://github.com/oral-history-digital/ohd/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/oral-history-digital/ohd/compare/v1.7.0...v1.8.0
[1.7.0]: https://github.com/oral-history-digital/ohd/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/oral-history-digital/ohd/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/oral-history-digital/ohd/compare/v1.4.4...v1.5.0
[1.4.4]: https://github.com/oral-history-digital/ohd/compare/v1.4.3...v1.4.4
[1.4.3]: https://github.com/oral-history-digital/ohd/compare/v1.4.2...v1.4.3
[1.4.2]: https://github.com/oral-history-digital/ohd/compare/v1.4.1...v1.4.2
[1.4.1]: https://github.com/oral-history-digital/ohd/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/oral-history-digital/ohd/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/oral-history-digital/ohd/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/oral-history-digital/ohd/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/oral-history-digital/ohd/compare/v1.1.13...v1.2.0
[1.1.13]: https://github.com/oral-history-digital/ohd/compare/v1.1.12...v1.1.13
[1.1.12]: https://github.com/oral-history-digital/ohd/compare/v1.1.11...v1.1.12
[1.1.11]: https://github.com/oral-history-digital/ohd/compare/v1.1.10...v1.1.11
[1.1.10]: https://github.com/oral-history-digital/ohd/compare/v1.1.9...v1.1.10
[1.1.9]: https://github.com/oral-history-digital/ohd/compare/v1.1.8...v1.1.9
[1.1.8]: https://github.com/oral-history-digital/ohd/compare/v1.1.7...v1.1.8
[1.1.7]: https://github.com/oral-history-digital/ohd/compare/v1.1.6...v1.1.7
[1.1.6]: https://github.com/oral-history-digital/ohd/compare/v1.1.5...v1.1.6
[1.1.5]: https://github.com/oral-history-digital/ohd/compare/v1.1.4...v1.1.5
[1.1.4]: https://github.com/oral-history-digital/ohd/compare/v1.1.3...v1.1.4
[1.1.3]: https://github.com/oral-history-digital/ohd/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/oral-history-digital/ohd/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/oral-history-digital/ohd/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/oral-history-digital/ohd/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/oral-history-digital/ohd/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/oral-history-digital/ohd/releases/tag/v1.0.0
