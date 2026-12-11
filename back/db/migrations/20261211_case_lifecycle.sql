-- Apply once to an existing database before starting the updated application.
ALTER TABLE trial_case
  ADD COLUMN deleted_at DATETIME NULL,
  ADD COLUMN closed_at DATETIME NULL,
  ADD COLUMN closure_request_id CHAR(36) NULL,
  ADD COLUMN closure_requested_by BIGINT NULL,
  ADD COLUMN closure_requested_at DATETIME NULL;
