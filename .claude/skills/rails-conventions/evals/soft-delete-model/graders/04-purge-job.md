---
type: llm
focus: outcome
weight: 1
---

app/jobs/purge_deleted_dossier_cv_variants_job.rb defines PurgeDeletedDossierCvVariantsJob (queue_as :default) that destroys Dossier::CvVariant.discarded rows deleted more than DELETION_RETENTION_PERIOD ago, with destroy_all (not delete_all)
