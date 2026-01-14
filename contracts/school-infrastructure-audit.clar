;; School Infrastructure Audit System
;; A blockchain-based platform for tracking and reporting school facility conditions
;; to ensure transparent funding allocation and maintenance prioritization

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-school-not-found (err u102))
(define-constant err-audit-not-found (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-funding-not-found (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-already-approved (err u109))
(define-constant err-not-auditor (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-invalid-capacity (err u112))

;; Data Variables
(define-data-var school-id-nonce uint u0)
(define-data-var audit-id-nonce uint u0)
(define-data-var funding-id-nonce uint u0)
(define-data-var total-schools uint u0)
(define-data-var total-audits uint u0)
(define-data-var total-funding-allocated uint u0)
(define-data-var system-paused bool false)

;; Data Maps

;; School registry storing all registered educational facilities
(define-map schools
  { school-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    district: (string-ascii 50),
    principal: principal,
    student-capacity: uint,
    current-enrollment: uint,
    year-established: uint,
    facility-type: (string-ascii 30),
    overall-condition-score: uint,
    last-audit-date: uint,
    active: bool,
    registered-at: uint,
    registered-by: principal
  }
)

;; Audit reports containing detailed condition assessments
(define-map audits
  { audit-id: uint }
  {
    school-id: uint,
    auditor: principal,
    audit-date: uint,
    structural-score: uint,
    electrical-score: uint,
    plumbing-score: uint,
    safety-score: uint,
    accessibility-score: uint,
    overall-score: uint,
    critical-issues: (string-ascii 500),
    recommendations: (string-ascii 500),
    estimated-repair-cost: uint,
    priority-level: uint,
    evidence-hash: (string-ascii 100),
    verified: bool,
    verified-by: (optional principal)
  }
)

;; Funding requests linked to audit findings
(define-map funding-requests
  { funding-id: uint }
  {
    school-id: uint,
    audit-id: uint,
    requested-amount: uint,
    approved-amount: uint,
    requester: principal,
    request-date: uint,
    justification: (string-ascii 300),
    category: (string-ascii 50),
    status: (string-ascii 20),
    approved-by: (optional principal),
    approval-date: (optional uint),
    disbursed: bool,
    disbursement-date: (optional uint),
    completion-date: (optional uint)
  }
)

;; Authorized auditors who can perform inspections
(define-map authorized-auditors
  { auditor: principal }
  {
    name: (string-ascii 100),
    certification: (string-ascii 50),
    authorized-date: uint,
    authorized-by: principal,
    active: bool,
    audits-completed: uint
  }
)

;; School audit history for quick lookups
(define-map school-audit-history
  { school-id: uint, index: uint }
  { audit-id: uint }
)

;; Track number of audits per school
(define-map school-audit-count
  { school-id: uint }
  { count: uint }
)

;; School funding history
(define-map school-funding-history
  { school-id: uint, index: uint }
  { funding-id: uint }
)

;; Track funding requests per school
(define-map school-funding-count
  { school-id: uint }
  { count: uint }
)

;; Administrative permissions
(define-map administrators
  { admin: principal }
  { authorized: bool, added-at: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is an administrator
(define-private (is-administrator)
  (default-to false (get authorized (map-get? administrators { admin: tx-sender })))
)

;; Check if caller is authorized auditor
(define-private (is-authorized-auditor (auditor principal))
  (default-to false (get active (map-get? authorized-auditors { auditor: auditor })))
)

;; Validate condition score is between 0-100
(define-private (is-valid-score (score uint))
  (and (>= score u0) (<= score u100))
)

;; Calculate overall condition score from component scores
(define-private (calculate-overall-score 
    (structural uint) 
    (electrical uint) 
    (plumbing uint) 
    (safety uint) 
    (accessibility uint))
  (/ (+ structural electrical plumbing safety accessibility) u5)
)

;; Public Functions

;; Register a new school in the system
(define-public (register-school
    (name (string-ascii 100))
    (location (string-ascii 150))
    (district (string-ascii 50))
    (principal-address principal)
    (student-capacity uint)
    (current-enrollment uint)
    (year-established uint)
    (facility-type (string-ascii 30)))
  (let
    (
      (new-school-id (+ (var-get school-id-nonce) u1))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (not (var-get system-paused)) err-invalid-status)
    (asserts! (> student-capacity u0) err-invalid-capacity)
    
    (map-set schools
      { school-id: new-school-id }
      {
        name: name,
        location: location,
        district: district,
        principal: principal-address,
        student-capacity: student-capacity,
        current-enrollment: current-enrollment,
        year-established: year-established,
        facility-type: facility-type,
        overall-condition-score: u0,
        last-audit-date: u0,
        active: true,
        registered-at: stacks-block-height,
        registered-by: tx-sender
      }
    )
    
    (var-set school-id-nonce new-school-id)
    (var-set total-schools (+ (var-get total-schools) u1))
    (ok new-school-id)
  )
)

;; Authorize a new auditor
(define-public (authorize-auditor
    (auditor principal)
    (name (string-ascii 100))
    (certification (string-ascii 50)))
  (begin
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (is-none (map-get? authorized-auditors { auditor: auditor })) err-already-exists)
    
    (map-set authorized-auditors
      { auditor: auditor }
      {
        name: name,
        certification: certification,
        authorized-date: stacks-block-height,
        authorized-by: tx-sender,
        active: true,
        audits-completed: u0
      }
    )
    (ok true)
  )
)

;; Submit a comprehensive audit report for a school
(define-public (submit-audit
    (school-id uint)
    (structural-score uint)
    (electrical-score uint)
    (plumbing-score uint)
    (safety-score uint)
    (accessibility-score uint)
    (critical-issues (string-ascii 500))
    (recommendations (string-ascii 500))
    (estimated-repair-cost uint)
    (priority-level uint)
    (evidence-hash (string-ascii 100)))
  (let
    (
      (new-audit-id (+ (var-get audit-id-nonce) u1))
      (overall (calculate-overall-score structural-score electrical-score plumbing-score safety-score accessibility-score))
      (school-data (unwrap! (map-get? schools { school-id: school-id }) err-school-not-found))
      (audit-count (default-to u0 (get count (map-get? school-audit-count { school-id: school-id }))))
    )
    (asserts! (is-authorized-auditor tx-sender) err-not-auditor)
    (asserts! (is-valid-score structural-score) err-invalid-score)
    (asserts! (is-valid-score electrical-score) err-invalid-score)
    (asserts! (is-valid-score plumbing-score) err-invalid-score)
    (asserts! (is-valid-score safety-score) err-invalid-score)
    (asserts! (is-valid-score accessibility-score) err-invalid-score)
    (asserts! (<= priority-level u5) err-invalid-score)
    
    (map-set audits
      { audit-id: new-audit-id }
      {
        school-id: school-id,
        auditor: tx-sender,
        audit-date: stacks-block-height,
        structural-score: structural-score,
        electrical-score: electrical-score,
        plumbing-score: plumbing-score,
        safety-score: safety-score,
        accessibility-score: accessibility-score,
        overall-score: overall,
        critical-issues: critical-issues,
        recommendations: recommendations,
        estimated-repair-cost: estimated-repair-cost,
        priority-level: priority-level,
        evidence-hash: evidence-hash,
        verified: false,
        verified-by: none
      }
    )
    
    ;; Update school condition score and last audit date
    (map-set schools
      { school-id: school-id }
      (merge school-data {
        overall-condition-score: overall,
        last-audit-date: stacks-block-height
      })
    )
    
    ;; Add to school audit history
    (map-set school-audit-history
      { school-id: school-id, index: audit-count }
      { audit-id: new-audit-id }
    )
    
    (map-set school-audit-count
      { school-id: school-id }
      { count: (+ audit-count u1) }
    )
    
    ;; Update auditor stats
    (let
      (
        (auditor-data (unwrap! (map-get? authorized-auditors { auditor: tx-sender }) err-not-auditor))
      )
      (map-set authorized-auditors
        { auditor: tx-sender }
        (merge auditor-data { audits-completed: (+ (get audits-completed auditor-data) u1) })
      )
    )
    
    (var-set audit-id-nonce new-audit-id)
    (var-set total-audits (+ (var-get total-audits) u1))
    (ok new-audit-id)
  )
)

;; Verify an audit report (administrator only)
(define-public (verify-audit (audit-id uint))
  (let
    (
      (audit-data (unwrap! (map-get? audits { audit-id: audit-id }) err-audit-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (not (get verified audit-data)) err-already-approved)
    
    (map-set audits
      { audit-id: audit-id }
      (merge audit-data {
        verified: true,
        verified-by: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; Submit funding request based on audit findings
(define-public (request-funding
    (school-id uint)
    (audit-id uint)
    (requested-amount uint)
    (justification (string-ascii 300))
    (category (string-ascii 50)))
  (let
    (
      (new-funding-id (+ (var-get funding-id-nonce) u1))
      (school-data (unwrap! (map-get? schools { school-id: school-id }) err-school-not-found))
      (audit-data (unwrap! (map-get? audits { audit-id: audit-id }) err-audit-not-found))
      (funding-count (default-to u0 (get count (map-get? school-funding-count { school-id: school-id }))))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (is-eq (get school-id audit-data) school-id) err-audit-not-found)
    (asserts! (> requested-amount u0) err-invalid-amount)
    
    (map-set funding-requests
      { funding-id: new-funding-id }
      {
        school-id: school-id,
        audit-id: audit-id,
        requested-amount: requested-amount,
        approved-amount: u0,
        requester: tx-sender,
        request-date: stacks-block-height,
        justification: justification,
        category: category,
        status: "pending",
        approved-by: none,
        approval-date: none,
        disbursed: false,
        disbursement-date: none,
        completion-date: none
      }
    )
    
    ;; Add to school funding history
    (map-set school-funding-history
      { school-id: school-id, index: funding-count }
      { funding-id: new-funding-id }
    )
    
    (map-set school-funding-count
      { school-id: school-id }
      { count: (+ funding-count u1) }
    )
    
    (var-set funding-id-nonce new-funding-id)
    (ok new-funding-id)
  )
)

;; Approve funding request
(define-public (approve-funding (funding-id uint) (approved-amount uint))
  (let
    (
      (funding-data (unwrap! (map-get? funding-requests { funding-id: funding-id }) err-funding-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (is-eq (get status funding-data) "pending") err-already-approved)
    (asserts! (<= approved-amount (get requested-amount funding-data)) err-invalid-amount)
    
    (map-set funding-requests
      { funding-id: funding-id }
      (merge funding-data {
        approved-amount: approved-amount,
        status: "approved",
        approved-by: (some tx-sender),
        approval-date: (some stacks-block-height)
      })
    )
    
    (var-set total-funding-allocated (+ (var-get total-funding-allocated) approved-amount))
    (ok true)
  )
)

;; Reject funding request
(define-public (reject-funding (funding-id uint))
  (let
    (
      (funding-data (unwrap! (map-get? funding-requests { funding-id: funding-id }) err-funding-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (is-eq (get status funding-data) "pending") err-invalid-status)
    
    (map-set funding-requests
      { funding-id: funding-id }
      (merge funding-data {
        status: "rejected",
        approved-by: (some tx-sender),
        approval-date: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Mark funding as disbursed
(define-public (disburse-funding (funding-id uint))
  (let
    (
      (funding-data (unwrap! (map-get? funding-requests { funding-id: funding-id }) err-funding-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (is-eq (get status funding-data) "approved") err-invalid-status)
    (asserts! (not (get disbursed funding-data)) err-already-approved)
    
    (map-set funding-requests
      { funding-id: funding-id }
      (merge funding-data {
        disbursed: true,
        disbursement-date: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Mark repair project as complete
(define-public (mark-project-complete (funding-id uint))
  (let
    (
      (funding-data (unwrap! (map-get? funding-requests { funding-id: funding-id }) err-funding-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (get disbursed funding-data) err-invalid-status)
    
    (map-set funding-requests
      { funding-id: funding-id }
      (merge funding-data {
        status: "completed",
        completion-date: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Update school enrollment data
(define-public (update-school-enrollment (school-id uint) (new-enrollment uint))
  (let
    (
      (school-data (unwrap! (map-get? schools { school-id: school-id }) err-school-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    (asserts! (<= new-enrollment (get student-capacity school-data)) err-invalid-capacity)
    
    (map-set schools
      { school-id: school-id }
      (merge school-data { current-enrollment: new-enrollment })
    )
    (ok true)
  )
)

;; Deactivate a school
(define-public (deactivate-school (school-id uint))
  (let
    (
      (school-data (unwrap! (map-get? schools { school-id: school-id }) err-school-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set schools
      { school-id: school-id }
      (merge school-data { active: false })
    )
    (ok true)
  )
)

;; Revoke auditor authorization
(define-public (revoke-auditor (auditor principal))
  (let
    (
      (auditor-data (unwrap! (map-get? authorized-auditors { auditor: auditor }) err-not-auditor))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) err-not-authorized)
    
    (map-set authorized-auditors
      { auditor: auditor }
      (merge auditor-data { active: false })
    )
    (ok true)
  )
)

;; Add administrator
(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set administrators
      { admin: admin }
      { authorized: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Remove administrator
(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set administrators
      { admin: admin }
      { authorized: false, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Pause system (emergency only)
(define-public (pause-system)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set system-paused true)
    (ok true)
  )
)

;; Resume system
(define-public (resume-system)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set system-paused false)
    (ok true)
  )
)

;; Read-only Functions

;; Get school information
(define-read-only (get-school-info (school-id uint))
  (map-get? schools { school-id: school-id })
)

;; Get audit details
(define-read-only (get-audit-details (audit-id uint))
  (map-get? audits { audit-id: audit-id })
)

;; Get funding request details
(define-read-only (get-funding-request (funding-id uint))
  (map-get? funding-requests { funding-id: funding-id })
)

;; Get auditor information
(define-read-only (get-auditor-info (auditor principal))
  (map-get? authorized-auditors { auditor: auditor })
)

;; Get school audit count
(define-read-only (get-school-audit-count (school-id uint))
  (default-to u0 (get count (map-get? school-audit-count { school-id: school-id })))
)

;; Get school funding count
(define-read-only (get-school-funding-count (school-id uint))
  (default-to u0 (get count (map-get? school-funding-count { school-id: school-id })))
)

;; Get specific audit from school history
(define-read-only (get-school-audit-by-index (school-id uint) (index uint))
  (map-get? school-audit-history { school-id: school-id, index: index })
)

;; Get specific funding from school history
(define-read-only (get-school-funding-by-index (school-id uint) (index uint))
  (map-get? school-funding-history { school-id: school-id, index: index })
)

;; Get total number of schools
(define-read-only (get-total-schools)
  (var-get total-schools)
)

;; Get total number of audits
(define-read-only (get-total-audits)
  (var-get total-audits)
)

;; Get total funding allocated
(define-read-only (get-total-funding-allocated)
  (var-get total-funding-allocated)
)

;; Check if system is paused
(define-read-only (is-system-paused)
  (var-get system-paused)
)

;; Check if address is administrator
(define-read-only (check-administrator (admin principal))
  (default-to false (get authorized (map-get? administrators { admin: admin })))
)

;; Check if address is active auditor
(define-read-only (check-auditor (auditor principal))
  (default-to false (get active (map-get? authorized-auditors { auditor: auditor })))
)

;; title: school-infrastructure-audit
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

