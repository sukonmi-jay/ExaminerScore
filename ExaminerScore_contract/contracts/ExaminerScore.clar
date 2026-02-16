;; title: ExaminerScore
;; version: 1.0.0
;; summary: Security examiner reputation contract tracking audit completion rates, vulnerability findings accuracy, and client feedback
;; description: This contract manages security examiner reputations with multi-sig credibility verification.
;;              It tracks audit completion rates, vulnerability findings accuracy, and client feedback scores.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-insufficient-signatures (err u105))
(define-constant err-already-signed (err u106))
(define-constant err-invalid-params (err u107))

;; Minimum required signatures for credibility verification
(define-constant min-required-signatures u3)

;; data vars
(define-data-var next-examiner-id uint u1)
(define-data-var next-audit-id uint u1)
(define-data-var next-verification-id uint u1)

;; data maps

;; Examiner profile with reputation metrics
(define-map examiners
    { examiner: principal }
    {
        examiner-id: uint,
        total-audits: uint,
        completed-audits: uint,
        total-vulnerabilities-found: uint,
        accurate-vulnerabilities: uint,
        total-feedback-score: uint,
        feedback-count: uint,
        is-active: bool,
        registration-height: uint
    }
)

;; Audit records
(define-map audits
    { audit-id: uint }
    {
        examiner: principal,
        project-name: (string-ascii 100),
        vulnerabilities-found: uint,
        vulnerabilities-confirmed: uint,
        completion-status: bool,
        client: principal,
        created-height: uint,
        completed-height: (optional uint)
    }
)

;; Client feedback for examiners
(define-map feedback
    { audit-id: uint }
    {
        examiner: principal,
        client: principal,
        score: uint,  ;; Score out of 100
        comment: (string-utf8 500),
        submitted-height: uint
    }
)

;; Multi-sig credibility verification requests
(define-map verification-requests
    { verification-id: uint }
    {
        examiner: principal,
        verification-type: (string-ascii 50),
        description: (string-utf8 500),
        required-signatures: uint,
        current-signatures: uint,
        is-approved: bool,
        created-height: uint
    }
)

;; Track signatures for verification requests
(define-map verification-signatures
    { verification-id: uint, signer: principal }
    { signed: bool, signed-height: uint }
)

;; Authorized verifiers who can sign verification requests
(define-map authorized-verifiers
    { verifier: principal }
    { is-authorized: bool, authorized-height: uint }
)

;; public functions

;; Register a new examiner
(define-public (register-examiner)
    (let
        (
            (examiner tx-sender)
            (examiner-id (var-get next-examiner-id))
        )
        (asserts! (is-none (map-get? examiners { examiner: examiner })) err-already-exists)
        (map-set examiners
            { examiner: examiner }
            {
                examiner-id: examiner-id,
                total-audits: u0,
                completed-audits: u0,
                total-vulnerabilities-found: u0,
                accurate-vulnerabilities: u0,
                total-feedback-score: u0,
                feedback-count: u0,
                is-active: true,
                registration-height: stacks-block-height
            }
        )
        (var-set next-examiner-id (+ examiner-id u1))
        (ok examiner-id)
    )
)

;; Create a new audit record
(define-public (create-audit (project-name (string-ascii 100)) (client principal))
    (let
        (
            (examiner tx-sender)
            (audit-id (var-get next-audit-id))
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
        )
        (asserts! (get is-active examiner-data) err-unauthorized)
        (map-set audits
            { audit-id: audit-id }
            {
                examiner: examiner,
                project-name: project-name,
                vulnerabilities-found: u0,
                vulnerabilities-confirmed: u0,
                completion-status: false,
                client: client,
                created-height: stacks-block-height,
                completed-height: none
            }
        )
        ;; Update examiner's total audits
        (map-set examiners
            { examiner: examiner }
            (merge examiner-data { total-audits: (+ (get total-audits examiner-data) u1) })
        )
        (var-set next-audit-id (+ audit-id u1))
        (ok audit-id)
    )
)

;; Complete an audit and report vulnerabilities
(define-public (complete-audit (audit-id uint) (vulnerabilities-found uint) (vulnerabilities-confirmed uint))
    (let
        (
            (examiner tx-sender)
            (audit-data (unwrap! (map-get? audits { audit-id: audit-id }) err-not-found))
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
        )
        (asserts! (is-eq examiner (get examiner audit-data)) err-unauthorized)
        (asserts! (not (get completion-status audit-data)) err-invalid-params)
        (asserts! (<= vulnerabilities-confirmed vulnerabilities-found) err-invalid-params)

        ;; Update audit record
        (map-set audits
            { audit-id: audit-id }
            (merge audit-data {
                vulnerabilities-found: vulnerabilities-found,
                vulnerabilities-confirmed: vulnerabilities-confirmed,
                completion-status: true,
                completed-height: (some stacks-block-height)
            })
        )

        ;; Update examiner metrics
        (map-set examiners
            { examiner: examiner }
            (merge examiner-data {
                completed-audits: (+ (get completed-audits examiner-data) u1),
                total-vulnerabilities-found: (+ (get total-vulnerabilities-found examiner-data) vulnerabilities-found),
                accurate-vulnerabilities: (+ (get accurate-vulnerabilities examiner-data) vulnerabilities-confirmed)
            })
        )
        (ok true)
    )
)

;; Submit client feedback for an audit
(define-public (submit-feedback (audit-id uint) (score uint) (comment (string-utf8 500)))
    (let
        (
            (client tx-sender)
            (audit-data (unwrap! (map-get? audits { audit-id: audit-id }) err-not-found))
            (examiner (get examiner audit-data))
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
        )
        (asserts! (is-eq client (get client audit-data)) err-unauthorized)
        (asserts! (get completion-status audit-data) err-invalid-params)
        (asserts! (<= score u100) err-invalid-score)
        (asserts! (is-none (map-get? feedback { audit-id: audit-id })) err-already-exists)

        ;; Store feedback
        (map-set feedback
            { audit-id: audit-id }
            {
                examiner: examiner,
                client: client,
                score: score,
                comment: comment,
                submitted-height: stacks-block-height
            }
        )

        ;; Update examiner's feedback metrics
        (map-set examiners
            { examiner: examiner }
            (merge examiner-data {
                total-feedback-score: (+ (get total-feedback-score examiner-data) score),
                feedback-count: (+ (get feedback-count examiner-data) u1)
            })
        )
        (ok true)
    )
)

;; Create a credibility verification request
(define-public (create-verification-request (verification-type (string-ascii 50)) (description (string-utf8 500)))
    (let
        (
            (examiner tx-sender)
            (verification-id (var-get next-verification-id))
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
        )
        (map-set verification-requests
            { verification-id: verification-id }
            {
                examiner: examiner,
                verification-type: verification-type,
                description: description,
                required-signatures: min-required-signatures,
                current-signatures: u0,
                is-approved: false,
                created-height: stacks-block-height
            }
        )
        (var-set next-verification-id (+ verification-id u1))
        (ok verification-id)
    )
)

;; Sign a verification request (multi-sig)
(define-public (sign-verification (verification-id uint))
    (let
        (
            (signer tx-sender)
            (verifier-data (unwrap! (map-get? authorized-verifiers { verifier: signer }) err-unauthorized))
            (verification-data (unwrap! (map-get? verification-requests { verification-id: verification-id }) err-not-found))
        )
        (asserts! (get is-authorized verifier-data) err-unauthorized)
        (asserts! (not (get is-approved verification-data)) err-invalid-params)
        (asserts! (is-none (map-get? verification-signatures { verification-id: verification-id, signer: signer })) err-already-signed)

        ;; Record signature
        (map-set verification-signatures
            { verification-id: verification-id, signer: signer }
            { signed: true, signed-height: stacks-block-height }
        )

        ;; Update verification request
        (let
            (
                (new-signature-count (+ (get current-signatures verification-data) u1))
            )
            (map-set verification-requests
                { verification-id: verification-id }
                (merge verification-data {
                    current-signatures: new-signature-count,
                    is-approved: (>= new-signature-count (get required-signatures verification-data))
                })
            )
            (ok new-signature-count)
        )
    )
)

;; Authorize a verifier (owner only)
(define-public (authorize-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-verifiers
            { verifier: verifier }
            { is-authorized: true, authorized-height: stacks-block-height }
        )
        (ok true)
    )
)

;; Revoke verifier authorization (owner only)
(define-public (revoke-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-verifiers
            { verifier: verifier }
            { is-authorized: false, authorized-height: stacks-block-height }
        )
        (ok true)
    )
)

;; Deactivate an examiner (owner only)
(define-public (deactivate-examiner (examiner principal))
    (let
        (
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set examiners
            { examiner: examiner }
            (merge examiner-data { is-active: false })
        )
        (ok true)
    )
)

;; read only functions

;; Get examiner profile and reputation metrics
(define-read-only (get-examiner (examiner principal))
    (ok (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
)

;; Calculate examiner's completion rate (percentage)
(define-read-only (get-completion-rate (examiner principal))
    (let
        (
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
            (total (get total-audits examiner-data))
            (completed (get completed-audits examiner-data))
        )
        (if (is-eq total u0)
            (ok u0)
            (ok (/ (* completed u100) total))
        )
    )
)

;; Calculate examiner's accuracy rate (percentage)
(define-read-only (get-accuracy-rate (examiner principal))
    (let
        (
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
            (total (get total-vulnerabilities-found examiner-data))
            (accurate (get accurate-vulnerabilities examiner-data))
        )
        (if (is-eq total u0)
            (ok u0)
            (ok (/ (* accurate u100) total))
        )
    )
)

;; Calculate examiner's average feedback score
(define-read-only (get-average-feedback (examiner principal))
    (let
        (
            (examiner-data (unwrap! (map-get? examiners { examiner: examiner }) err-not-found))
            (total-score (get total-feedback-score examiner-data))
            (count (get feedback-count examiner-data))
        )
        (if (is-eq count u0)
            (ok u0)
            (ok (/ total-score count))
        )
    )
)

;; Get audit details
(define-read-only (get-audit (audit-id uint))
    (ok (unwrap! (map-get? audits { audit-id: audit-id }) err-not-found))
)

;; Get feedback for an audit
(define-read-only (get-feedback (audit-id uint))
    (ok (unwrap! (map-get? feedback { audit-id: audit-id }) err-not-found))
)

;; Get verification request details
(define-read-only (get-verification-request (verification-id uint))
    (ok (unwrap! (map-get? verification-requests { verification-id: verification-id }) err-not-found))
)

;; Check if a verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
    (match (map-get? authorized-verifiers { verifier: verifier })
        verifier-data (ok (get is-authorized verifier-data))
        (ok false)
    )
)

;; Check if a verification request has been signed by a specific verifier
(define-read-only (has-signed-verification (verification-id uint) (signer principal))
    (match (map-get? verification-signatures { verification-id: verification-id, signer: signer })
        signature-data (ok (get signed signature-data))
        (ok false)
    )
)

;; Calculate overall reputation score (composite metric)
(define-read-only (get-reputation-score (examiner principal))
    (let
        (
            (completion-rate (unwrap-panic (get-completion-rate examiner)))
            (accuracy-rate (unwrap-panic (get-accuracy-rate examiner)))
            (avg-feedback (unwrap-panic (get-average-feedback examiner)))
        )
        ;; Weighted average: 30% completion, 40% accuracy, 30% feedback
        (ok (/ (+ (* completion-rate u30) (* accuracy-rate u40) (* avg-feedback u30)) u100))
    )
)
