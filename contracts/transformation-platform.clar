;; Healthcare Change Management Transformation Platform
;; Manages readiness assessment, communication planning, training coordination, and adoption tracking

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

(define-map readiness-assessments
    { assessment-id: uint }
    {
        organization: principal,
        readiness-score: uint,
        assessed-by: principal,
        assessment-date: uint,
        status: (string-ascii 20)
    }
)

(define-map communication-plans
    { plan-id: uint }
    {
        assessment-id: uint,
        plan-type: (string-ascii 50),
        created-by: principal,
        created-at: uint,
        approved: bool
    }
)

(define-map training-sessions
    { session-id: uint }
    {
        plan-id: uint,
        session-name: (string-ascii 100),
        scheduled-date: uint,
        coordinator: principal,
        completed: bool
    }
)

(define-map adoption-metrics
    { organization: principal, period: uint }
    {
        adoption-rate: uint,
        active-users: uint,
        recorded-by: principal,
        recorded-at: uint
    }
)

(define-map authorized-consultants
    { consultant: principal }
    { active: bool, specialization: (string-ascii 50) }
)

(define-data-var assessment-nonce uint u0)
(define-data-var plan-nonce uint u0)
(define-data-var session-nonce uint u0)

(define-public (conduct-readiness-assessment (organization principal) (readiness-score uint))
    (let
        (
            (assessment-id (+ (var-get assessment-nonce) u1))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (asserts! (<= readiness-score u100) err-not-found)
        (map-set readiness-assessments
            { assessment-id: assessment-id }
            {
                organization: organization,
                readiness-score: readiness-score,
                assessed-by: tx-sender,
                assessment-date: stacks-block-height,
                status: "completed"
            }
        )
        (var-set assessment-nonce assessment-id)
        (ok assessment-id)
    )
)

(define-public (create-communication-plan (assessment-id uint) (plan-type (string-ascii 50)))
    (let
        (
            (plan-id (+ (var-get plan-nonce) u1))
            (assessment (unwrap! (map-get? readiness-assessments { assessment-id: assessment-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set communication-plans
            { plan-id: plan-id }
            {
                assessment-id: assessment-id,
                plan-type: plan-type,
                created-by: tx-sender,
                created-at: stacks-block-height,
                approved: false
            }
        )
        (var-set plan-nonce plan-id)
        (ok plan-id)
    )
)

(define-public (schedule-training-session (plan-id uint) (session-name (string-ascii 100)) (scheduled-date uint))
    (let
        (
            (session-id (+ (var-get session-nonce) u1))
            (plan (unwrap! (map-get? communication-plans { plan-id: plan-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set training-sessions
            { session-id: session-id }
            {
                plan-id: plan-id,
                session-name: session-name,
                scheduled-date: scheduled-date,
                coordinator: tx-sender,
                completed: false
            }
        )
        (var-set session-nonce session-id)
        (ok session-id)
    )
)

(define-public (record-adoption-metrics (organization principal) (period uint) (adoption-rate uint) (active-users uint))
    (let
        (
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (asserts! (<= adoption-rate u100) err-not-found)
        (map-set adoption-metrics
            { organization: organization, period: period }
            {
                adoption-rate: adoption-rate,
                active-users: active-users,
                recorded-by: tx-sender,
                recorded-at: stacks-block-height
            }
        )
        (ok true)
    )
)

(define-public (add-consultant (consultant principal) (specialization (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-consultants
            { consultant: consultant }
            { active: true, specialization: specialization }
        )
        (ok true)
    )
)

(define-public (mark-training-completed (session-id uint))
    (let
        (
            (session (unwrap! (map-get? training-sessions { session-id: session-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set training-sessions
            { session-id: session-id }
            (merge session { completed: true })
        )
        (ok true)
    )
)

(define-read-only (get-readiness-assessment (assessment-id uint))
    (ok (map-get? readiness-assessments { assessment-id: assessment-id }))
)

(define-read-only (get-communication-plan (plan-id uint))
    (ok (map-get? communication-plans { plan-id: plan-id }))
)

(define-read-only (get-training-session (session-id uint))
    (ok (map-get? training-sessions { session-id: session-id }))
)

(define-read-only (get-adoption-metrics (organization principal) (period uint))
    (ok (map-get? adoption-metrics { organization: organization, period: period }))
)

